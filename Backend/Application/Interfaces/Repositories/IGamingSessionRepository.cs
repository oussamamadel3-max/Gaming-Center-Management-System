using Domain.Entities.Gaming;
using Domain.Enums;

namespace Application.Interfaces.Repositories;

public interface IGamingSessionRepository : IRepository<GamingSession>
{
    Task<GamingSession?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<GamingSession?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default);
    Task<GamingSession?> GetActiveSessionForDeviceAsync(Guid deviceId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<GamingSession>> GetActiveSessionsByCenterAsync(Guid centerId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<GamingSession>> GetCompletedInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, CancellationToken cancellationToken = default);

    /// <summary>
    /// Lists gaming sessions for a center with optional device, type, status, and UTC date-range filters.
    /// </summary>
    Task<IReadOnlyList<GamingSession>> ListByCenterAsync(
        Guid centerId,
        Guid? deviceId = null,
        DeviceType? deviceType = null,
        SessionStatus? status = null,
        DateTimeOffset? fromUtc = null,
        DateTimeOffset? toUtc = null,
        CancellationToken cancellationToken = default);

    /// <summary>One page of the same filter as <see cref="ListByCenterAsync"/>, newest start time first.</summary>
    Task<(IReadOnlyList<GamingSession> Items, int TotalCount)> ListPageByCenterAsync(
        Guid centerId,
        Guid? deviceId,
        DeviceType? deviceType,
        SessionStatus? status,
        DateTimeOffset? fromUtc,
        DateTimeOffset? toUtc,
        int skip,
        int take,
        CancellationToken cancellationToken = default);
}
