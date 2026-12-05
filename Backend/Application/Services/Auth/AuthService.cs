using Application.Common.Permissions;
using Application.Common.Security;
using Application.Dtos.Auth;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Application.Options;
using Domain.Entities.Auth;
using Domain.Entities.Gaming;
using Microsoft.Extensions.Options;

namespace Application.Services.Auth;

/// <summary>
/// Thin auth orchestration; Identity persistence lives behind IUserAccountStore / ITokenService (Infrastructure).
/// </summary>
public class AuthService : IAuthService
{
    private readonly IUserAccountStore _userAccounts;
    private readonly ITokenService _tokenService;
    private readonly ICurrentUser _currentUser;
    private readonly IUnitOfWork _unitOfWork;
    private readonly SessionSecurityOptions _sessionOptions;

    public AuthService(
        IUserAccountStore userAccounts,
        ITokenService tokenService,
        ICurrentUser currentUser,
        IOptions<SessionSecurityOptions> sessionOptions,
        IUnitOfWork unitOfWork)
    {
        _userAccounts = userAccounts;
        _tokenService = tokenService;
        _currentUser = currentUser;
        _sessionOptions = sessionOptions.Value;
        _unitOfWork = unitOfWork;
    }

    public async Task<LoginResponse> LoginAsync(LoginRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _userAccounts.FindByUserNameAsync(request.UserName.Trim(), cancellationToken);
        if (user is null || !user.IsActive)
            throw new UnauthorizedAppException("اسم المستخدم أو كلمة المرور غير صحيحة.");

        var valid = await _userAccounts.CheckPasswordAsync(user, request.Password, cancellationToken);
        if (!valid)
            throw new UnauthorizedAppException("اسم المستخدم أو كلمة المرور غير صحيحة.");

        await EnsureCenterAllowsLoginAsync(user, cancellationToken);
        return await IssueTokensAsync(user, cancellationToken);
    }

    public async Task<LoginResponse> RefreshAsync(RefreshRequest request, CancellationToken cancellationToken = default)
    {
        var hash = _tokenService.HashToken(request.RefreshToken);
        var existing = await _userAccounts.FindRefreshTokenByHashAsync(hash, cancellationToken)
            ?? throw new UnauthorizedAppException("رمز التحديث غير صالح.");

        if (existing.IsRevoked || existing.ExpiresAtUtc <= DateTimeOffset.UtcNow)
            throw new UnauthorizedAppException("رمز التحديث منتهٍ أو ملغى.");

        var user = await _userAccounts.FindByIdAsync(existing.UserId, cancellationToken)
            ?? throw new UnauthorizedAppException("المستخدم غير موجود.");

        if (!user.IsActive)
            throw new UnauthorizedAppException("الحساب غير نشط.");

        await EnsureCenterAllowsLoginAsync(user, cancellationToken);

        var newRefresh = _tokenService.GenerateRefreshToken();
        var newHash = _tokenService.HashToken(newRefresh);
        await _userAccounts.RevokeRefreshTokenAsync(existing, newHash, cancellationToken);

        var response = await IssueTokensAsync(user, cancellationToken, newRefresh, newHash);
        return response;
    }

    public async Task LogoutAsync(CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_currentUser.UserId))
            return;

        await _userAccounts.RevokeAuthenticationSessionsAsync(_currentUser.UserId, cancellationToken);
    }

    /// <inheritdoc />
    public async Task ChangePasswordAsync(ChangePasswordRequest request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_currentUser.UserId))
            throw new UnauthorizedAppException();

        if (_currentUser.IsServiceProvider || _currentUser.CenterId is null)
            throw new ForbiddenException("تغيير كلمة المرور متاح لصاحب المركز فقط.");

        var user = await _userAccounts.FindByIdAsync(_currentUser.UserId, cancellationToken)
            ?? throw new UnauthorizedAppException();

        if (request.NewPassword != request.ConfirmPassword)
            throw new BadRequestException("تأكيد كلمة المرور غير مطابق.");

        var (succeeded, _) = await _userAccounts.ChangePasswordAsync(
            user,
            request.CurrentPassword,
            request.NewPassword,
            cancellationToken);

        if (!succeeded)
            throw new BadRequestException("كلمة المرور الحالية غير صحيحة.");

        // Close every other and current refresh session after a successful password change.
        await _userAccounts.RevokeAuthenticationSessionsAsync(_currentUser.UserId, cancellationToken);
    }

    public async Task<AuthUserDto?> GetCurrentUserAsync(CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_currentUser.UserId))
            return null;

        var user = await _userAccounts.FindByIdAsync(_currentUser.UserId, cancellationToken);
        if (user is null)
            return null;

        return await MapUserAsync(user, cancellationToken);
    }

    private async Task<LoginResponse> IssueTokensAsync(
        User user,
        CancellationToken cancellationToken,
        string? refreshToken = null,
        string? refreshHash = null)
    {
        var sessionId = Guid.NewGuid().ToString("N");
        var (accessToken, expiresAt) = await _tokenService.CreateAccessTokenAsync(user, sessionId, cancellationToken);

        refreshToken ??= _tokenService.GenerateRefreshToken();
        refreshHash ??= _tokenService.HashToken(refreshToken);

        await _userAccounts.AddRefreshTokenAsync(new UserRefreshToken
        {
            UserId = user.Id,
            TokenHash = refreshHash,
            CreatedAtUtc = DateTimeOffset.UtcNow,
            ExpiresAtUtc = DateTimeOffset.UtcNow.AddDays(_sessionOptions.RefreshTokenDays)
        }, cancellationToken);

        await _userAccounts.AddAuthenticationSessionAsync(new AuthenticationSession
        {
            UserId = user.Id,
            SessionId = sessionId,
            SecurityStamp = user.SecurityStamp ?? Guid.NewGuid().ToString("N"),
            CreatedAtUtc = DateTimeOffset.UtcNow,
            LastSeenAtUtc = DateTimeOffset.UtcNow
        }, cancellationToken);

        return new LoginResponse
        {
            AccessToken = accessToken,
            RefreshToken = refreshToken,
            AccessTokenExpiresAtUtc = expiresAt,
            User = await MapUserAsync(user, cancellationToken)
        };
    }

    private async Task<AuthUserDto> MapUserAsync(User user, CancellationToken cancellationToken)
    {
        var permissions = await _userAccounts.GetPermissionsAsync(user, cancellationToken);
        var isServiceProvider = await _userAccounts.IsInRoleAsync(user, "ServiceProvider", cancellationToken)
            || permissions.Contains(SystemPermissions.ServiceProvider.ManageCenters);

        Center? center = null;
        if (user.CenterId is Guid centerId)
            center = await _unitOfWork.Centers.GetByIdAsync(centerId, cancellationToken);

        var now = DateTimeOffset.UtcNow;
        return new AuthUserDto
        {
            Id = user.Id,
            UserName = user.UserName ?? string.Empty,
            FullName = user.FullName,
            CenterId = user.CenterId,
            IsServiceProvider = isServiceProvider,
            Permissions = permissions,
            CreatedAtUtc = user.CreationDate,
            SubscriptionStartUtc = center?.SubscriptionStartUtc,
            SubscriptionEndUtc = center?.SubscriptionEndUtc,
            SubscriptionActive = center is not null
                && SubscriptionWindow.IsOpen(center.SubscriptionStartUtc, center.SubscriptionEndUtc, now)
        };
    }

    /// <summary>
    /// Inactive user is already rejected. An inactive or missing center uses the same generic login message.
    /// </summary>
    private async Task EnsureCenterAllowsLoginAsync(User user, CancellationToken cancellationToken)
    {
        if (user.CenterId is not Guid centerId)
            return;

        var center = await _unitOfWork.Centers.GetByIdAsync(centerId, cancellationToken);
        if (center is null || !center.IsActive)
            throw new UnauthorizedAppException("اسم المستخدم أو كلمة المرور غير صحيحة.");
    }
}
