using Application.Common.Security;
using Application.Exceptions;

namespace Application.Tests.Security;

public class CenterScopeGateTests
{
    private sealed class FakeCurrentUser : ICurrentUser
    {
        public string? UserId { get; init; }
        public Guid? CenterId { get; init; }
        public string? UserName { get; init; }
        public bool IsAuthenticated { get; init; }
        public bool IsServiceProvider { get; init; }
    }

    [Fact]
    public void EnsureCenterAccess_AllowsMatchingCenter()
    {
        var centerId = Guid.NewGuid();
        var gate = new CenterScopeGate(new FakeCurrentUser
        {
            IsAuthenticated = true,
            CenterId = centerId
        });

        gate.EnsureCenterAccess(centerId);
    }

    [Fact]
    public void EnsureCenterAccess_ThrowsForbidden_OnMismatch()
    {
        var gate = new CenterScopeGate(new FakeCurrentUser
        {
            IsAuthenticated = true,
            CenterId = Guid.NewGuid()
        });

        Assert.Throws<ForbiddenException>(() => gate.EnsureCenterAccess(Guid.NewGuid()));
    }

    [Fact]
    public void EnsureCenterAccess_RejectsServiceProvider()
    {
        var gate = new CenterScopeGate(new FakeCurrentUser
        {
            IsAuthenticated = true,
            IsServiceProvider = true,
            CenterId = null
        });

        Assert.Throws<ForbiddenException>(() => gate.EnsureCenterAccess(Guid.NewGuid()));
    }

    [Fact]
    public void RequireCenterId_ReturnsCenterId()
    {
        var centerId = Guid.NewGuid();
        var gate = new CenterScopeGate(new FakeCurrentUser
        {
            IsAuthenticated = true,
            CenterId = centerId
        });

        Assert.Equal(centerId, gate.RequireCenterId());
    }

    [Fact]
    public void RequireCenterId_Throws_WhenUnauthenticated()
    {
        var gate = new CenterScopeGate(new FakeCurrentUser { IsAuthenticated = false });
        Assert.Throws<UnauthorizedAppException>(() => gate.RequireCenterId());
    }
}
