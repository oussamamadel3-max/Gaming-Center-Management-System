using Application.Interfaces.Repositories;
using Domain.Entities.Gaming;
using Domain.Enums;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace Infrastructure.Repositories;

public class GamingSessionRepository : Repository<GamingSession>, IGamingSessionRepository
{
    public GamingSessionRepository(AppDbContext context) : base(context)
    {
    }

    public Task<GamingSession?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking()
            .Include(s => s.Device)
            .FirstOrDefaultAsync(s => s.Id == id, cancellationToken);

    public Task<GamingSession?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking()
            .Include(s => s.Device)
            .FirstOrDefaultAsync(s => s.Id == id && s.CenterId == centerId, cancellationToken);

    public Task<GamingSession?> GetActiveSessionForDeviceAsync(Guid deviceId, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking()
            .FirstOrDefaultAsync(s => s.DeviceId == deviceId && s.Status == SessionStatus.Active, cancellationToken);

    public async Task<IReadOnlyList<GamingSession>> GetActiveSessionsByCenterAsync(
        Guid centerId,
        CancellationToken cancellationToken = default)
        => await DbSet.AsNoTracking()
            .Include(s => s.Device)
            .Where(s => s.CenterId == centerId && s.Status == SessionStatus.Active)
            .OrderByDescending(s => s.StartTimeUtc)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<GamingSession>> GetCompletedInRangeAsync(
        Guid centerId,
        DateTimeOffset fromUtc,
        DateTimeOffset toUtc,
        CancellationToken cancellationToken = default)
        => await DbSet.AsNoTracking()
            .Include(s => s.Device)
            .Where(s => s.CenterId == centerId
                        && s.Status == SessionStatus.Completed
                        && s.EndTimeUtc >= fromUtc
                        && s.EndTimeUtc <= toUtc)
            .OrderByDescending(s => s.EndTimeUtc)
            .ToListAsync(cancellationToken);
}
