using Application.Common.Security;
using Application.Dtos.Auth;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Application.Options;
using Application.Services.Auth;
using Domain.Entities.Auth;
using Domain.Entities.Gaming;
using Microsoft.Extensions.Options;
using Moq;

namespace Application.Tests.Services;

public class AuthServiceTests
{
    private static IOptions<SessionSecurityOptions> DefaultSessionOptions()
        => Microsoft.Extensions.Options.Options.Create(new SessionSecurityOptions { AccessTokenMinutes = 15, RefreshTokenDays = 30 });

    [Fact]
    public async Task LoginAsync_ValidCredentials_IssuesTokensAndPersistsSession()
    {
        var centerId = Guid.NewGuid();
        var user = new User
        {
            Id = Guid.NewGuid().ToString("D"),
            UserName = "owner1",
            FullName = "Owner One",
            CenterId = centerId,
            IsActive = true
        };

        var store = new Mock<IUserAccountStore>();
        store.Setup(s => s.FindByUserNameAsync("owner1", It.IsAny<CancellationToken>())).ReturnsAsync(user);
        store.Setup(s => s.CheckPasswordAsync(user, "Pass123!", It.IsAny<CancellationToken>())).ReturnsAsync(true);
        store.Setup(s => s.GetPermissionsAsync(user, It.IsAny<CancellationToken>())).ReturnsAsync(new[] { "Devices.View" });
        store.Setup(s => s.IsInRoleAsync(user, "ServiceProvider", It.IsAny<CancellationToken>())).ReturnsAsync(false);

        var tokens = new Mock<ITokenService>();
        tokens.Setup(t => t.CreateAccessTokenAsync(user, It.IsAny<string>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(("jwt-access", DateTimeOffset.UtcNow.AddMinutes(15)));
        tokens.Setup(t => t.GenerateRefreshToken()).Returns("raw-refresh");
        tokens.Setup(t => t.HashToken("raw-refresh")).Returns("hashed-refresh");

        var currentUser = new Mock<ICurrentUser>();
        var svc = new AuthService(store.Object, tokens.Object, currentUser.Object, DefaultSessionOptions(), OpenCenters());

        var res = await svc.LoginAsync(new LoginRequest { UserName = " owner1 ", Password = "Pass123!" });

        Assert.Equal("jwt-access", res.AccessToken);
        Assert.Equal("raw-refresh", res.RefreshToken);
        Assert.Equal(centerId, res.User.CenterId);
        store.Verify(s => s.AddRefreshTokenAsync(It.Is<UserRefreshToken>(t => t.TokenHash == "hashed-refresh"), It.IsAny<CancellationToken>()), Times.Once);
        store.Verify(s => s.AddAuthenticationSessionAsync(It.Is<AuthenticationSession>(a => a.UserId == user.Id), It.IsAny<CancellationToken>()), Times.Once);
    }

    [Fact]
    public async Task LoginAsync_InvalidPassword_ThrowsUnauthorizedAppException()
    {
        var user = new User { Id = "u1", UserName = "owner1", IsActive = true };
        var store = new Mock<IUserAccountStore>();
        store.Setup(s => s.FindByUserNameAsync("owner1", It.IsAny<CancellationToken>())).ReturnsAsync(user);
        store.Setup(s => s.CheckPasswordAsync(user, "wrong", It.IsAny<CancellationToken>())).ReturnsAsync(false);

        var svc = new AuthService(store.Object, Mock.Of<ITokenService>(), Mock.Of<ICurrentUser>(), DefaultSessionOptions(), OpenCenters());

        await Assert.ThrowsAsync<UnauthorizedAppException>(() =>
            svc.LoginAsync(new LoginRequest { UserName = "owner1", Password = "wrong" }));
    }

    [Fact]
    public async Task LoginAsync_InactiveUser_ThrowsUnauthorizedAppException()
    {
        var user = new User { Id = "u1", UserName = "owner1", IsActive = false };
        var store = new Mock<IUserAccountStore>();
        store.Setup(s => s.FindByUserNameAsync("owner1", It.IsAny<CancellationToken>())).ReturnsAsync(user);

        var svc = new AuthService(store.Object, Mock.Of<ITokenService>(), Mock.Of<ICurrentUser>(), DefaultSessionOptions(), OpenCenters());

        await Assert.ThrowsAsync<UnauthorizedAppException>(() =>
            svc.LoginAsync(new LoginRequest { UserName = "owner1", Password = "any" }));
    }

    [Fact]
    public async Task RefreshAsync_ValidToken_RotatesRefreshToken()
    {
        var user = new User { Id = "u1", UserName = "owner1", IsActive = true, CenterId = Guid.NewGuid() };
        var stored = new UserRefreshToken
        {
            UserId = "u1",
            TokenHash = "old-hash",
            IsRevoked = false,
            ExpiresAtUtc = DateTimeOffset.UtcNow.AddDays(5)
        };

        var store = new Mock<IUserAccountStore>();
        store.Setup(s => s.FindRefreshTokenByHashAsync("old-hash", It.IsAny<CancellationToken>())).ReturnsAsync(stored);
        store.Setup(s => s.FindByIdAsync("u1", It.IsAny<CancellationToken>())).ReturnsAsync(user);
        store.Setup(s => s.GetPermissionsAsync(user, It.IsAny<CancellationToken>())).ReturnsAsync(Array.Empty<string>());
        store.Setup(s => s.IsInRoleAsync(user, "ServiceProvider", It.IsAny<CancellationToken>())).ReturnsAsync(false);

        var tokens = new Mock<ITokenService>();
        tokens.Setup(t => t.HashToken("old-raw")).Returns("old-hash");
        tokens.Setup(t => t.GenerateRefreshToken()).Returns("new-raw");
        tokens.Setup(t => t.HashToken("new-raw")).Returns("new-hash");
        tokens.Setup(t => t.CreateAccessTokenAsync(user, It.IsAny<string>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(("new-jwt", DateTimeOffset.UtcNow.AddMinutes(15)));

        var svc = new AuthService(store.Object, tokens.Object, Mock.Of<ICurrentUser>(), DefaultSessionOptions(), OpenCenters());
        var res = await svc.RefreshAsync(new RefreshRequest { RefreshToken = "old-raw" });

        Assert.Equal("new-jwt", res.AccessToken);
        Assert.Equal("new-raw", res.RefreshToken);
        store.Verify(s => s.RevokeRefreshTokenAsync(stored, "new-hash", It.IsAny<CancellationToken>()), Times.Once);
        store.Verify(s => s.AddRefreshTokenAsync(It.Is<UserRefreshToken>(t => t.TokenHash == "new-hash"), It.IsAny<CancellationToken>()), Times.Once);
    }

    [Fact]
    public async Task RefreshAsync_RevokedToken_ThrowsUnauthorizedAppException()
    {
        var stored = new UserRefreshToken
        {
            UserId = "u1",
            TokenHash = "revoked-hash",
            IsRevoked = true,
            ExpiresAtUtc = DateTimeOffset.UtcNow.AddDays(5)
        };

        var store = new Mock<IUserAccountStore>();
        store.Setup(s => s.FindRefreshTokenByHashAsync("revoked-hash", It.IsAny<CancellationToken>())).ReturnsAsync(stored);

        var tokens = new Mock<ITokenService>();
        tokens.Setup(t => t.HashToken("revoked-raw")).Returns("revoked-hash");

        var svc = new AuthService(store.Object, tokens.Object, Mock.Of<ICurrentUser>(), DefaultSessionOptions(), OpenCenters());

        await Assert.ThrowsAsync<UnauthorizedAppException>(() =>
            svc.RefreshAsync(new RefreshRequest { RefreshToken = "revoked-raw" }));
    }

    [Fact]
    public async Task LogoutAsync_AuthenticatedUser_RevokesSessions()
    {
        var store = new Mock<IUserAccountStore>();
        var currentUser = new Mock<ICurrentUser>();
        currentUser.SetupGet(c => c.UserId).Returns("u1");

        var svc = new AuthService(store.Object, Mock.Of<ITokenService>(), currentUser.Object, DefaultSessionOptions(), OpenCenters());
        await svc.LogoutAsync();

        store.Verify(s => s.RevokeAuthenticationSessionsAsync("u1", It.IsAny<CancellationToken>()), Times.Once);
    }

    [Fact]
    public async Task ChangePasswordAsync_Success_RevokesAllSessions()
    {
        var user = new User { Id = "u1", UserName = "owner1", IsActive = true, CenterId = Guid.NewGuid() };
        var store = new Mock<IUserAccountStore>();
        store.Setup(s => s.FindByIdAsync("u1", It.IsAny<CancellationToken>())).ReturnsAsync(user);
        store.Setup(s => s.ChangePasswordAsync(user, "Old!Pass1", "New!Pass1", It.IsAny<CancellationToken>()))
            .ReturnsAsync((true, Array.Empty<string>()));

        var currentUser = new Mock<ICurrentUser>();
        currentUser.SetupGet(c => c.UserId).Returns("u1");
        currentUser.SetupGet(c => c.IsServiceProvider).Returns(false);
        currentUser.SetupGet(c => c.CenterId).Returns(user.CenterId);

        var svc = new AuthService(store.Object, Mock.Of<ITokenService>(), currentUser.Object, DefaultSessionOptions(), OpenCenters());
        await svc.ChangePasswordAsync(new ChangePasswordRequest
        {
            CurrentPassword = "Old!Pass1",
            NewPassword = "New!Pass1",
            ConfirmPassword = "New!Pass1"
        });

        store.Verify(s => s.RevokeAuthenticationSessionsAsync("u1", It.IsAny<CancellationToken>()), Times.Once);
    }

    private static IUnitOfWork OpenCenters()
    {
        var centers = new Mock<ICenterRepository>();
        centers.Setup(c => c.GetByIdAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(new Center
            {
                IsActive = true,
                SubscriptionStartUtc = DateTimeOffset.UtcNow.AddDays(-1),
                SubscriptionEndUtc = DateTimeOffset.UtcNow.AddDays(30)
            });
        var uow = new Mock<IUnitOfWork>();
        uow.SetupGet(u => u.Centers).Returns(centers.Object);
        return uow.Object;
    }
}
