using Domain.Entities.Gaming;

namespace Application.Interfaces.Repositories;

public interface IGamingSessionRepository : IRepository<GamingSession>
{
    Task<GamingSession?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<GamingSession?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default);
    Task<GamingSession?> GetActiveSessionForDeviceAsync(Guid deviceId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<GamingSession>> GetActiveSessionsByCenterAsync(Guid centerId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<GamingSession>> GetCompletedInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, CancellationToken cancellationToken = default);
}
