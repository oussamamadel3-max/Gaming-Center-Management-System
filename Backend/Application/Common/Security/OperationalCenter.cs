using Application.Exceptions;
using Application.Interfaces.Repositories;

namespace Application.Common.Security;

/// <summary>
/// Resolves the caller's center and rejects operational work when the account
/// is disabled or the subscription window is not open. Do not call this from
/// profile, password change, or logout.
/// </summary>
public static class OperationalCenter
{
    /// <summary>
    /// Returns the authenticated center id after the subscription gate.
    /// A service provider is rejected by <see cref="CenterScopeGate.RequireCenterId"/>.
    /// </summary>
    public static async Task<Guid> RequireAsync(
        CenterScopeGate gate,
        IUnitOfWork unitOfWork,
        CancellationToken cancellationToken)
    {
        var centerId = gate.RequireCenterId();
        var center = await unitOfWork.Centers.GetByIdAsync(centerId, cancellationToken);
        if (center is null || !center.IsActive)
            throw new ForbiddenException("هذا الحساب غير متاح.");

        if (!SubscriptionWindow.IsOpen(center.SubscriptionStartUtc, center.SubscriptionEndUtc, DateTimeOffset.UtcNow))
            throw new SubscriptionInactiveException();

        return centerId;
    }
}
