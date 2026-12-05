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

    /// <summary>
    /// Lists gaming sessions for a center with optional device, device type, status, and UTC start-time range filters.
    /// </summary>
    public async Task<IReadOnlyList<GamingSession>> ListByCenterAsync(
        Guid centerId,
        Guid? deviceId = null,
        DeviceType? deviceType = null,
        SessionStatus? status = null,
        DateTimeOffset? fromUtc = null,
        DateTimeOffset? toUtc = null,
        CancellationToken cancellationToken = default)
    {
        return await ApplyListFilter(centerId, deviceId, deviceType, status, fromUtc, toUtc)
            .Include(s => s.Device)
            .OrderByDescending(s => s.StartTimeUtc)
            .ToListAsync(cancellationToken);
    }

    /// <inheritdoc />
    public async Task<(IReadOnlyList<GamingSession> Items, int TotalCount)> ListPageByCenterAsync(
        Guid centerId,
        Guid? deviceId,
        DeviceType? deviceType,
        SessionStatus? status,
        DateTimeOffset? fromUtc,
        DateTimeOffset? toUtc,
        int skip,
        int take,
        CancellationToken cancellationToken = default)
    {
        var filtered = ApplyListFilter(centerId, deviceId, deviceType, status, fromUtc, toUtc);
        var total = await filtered.CountAsync(cancellationToken);
        var items = await filtered
            .OrderByDescending(s => s.StartTimeUtc)
            .ThenByDescending(s => s.Id)
            .Skip(skip)
            .Take(take)
            .Include(s => s.Device)
            .ToListAsync(cancellationToken);
        return (items, total);
    }

    private IQueryable<GamingSession> ApplyListFilter(
        Guid centerId,
        Guid? deviceId,
        DeviceType? deviceType,
        SessionStatus? status,
        DateTimeOffset? fromUtc,
        DateTimeOffset? toUtc)
    {
        var query = DbSet.AsNoTracking().Where(s => s.CenterId == centerId);
        if (deviceId.HasValue)
            query = query.Where(s => s.DeviceId == deviceId.Value);
        if (deviceType.HasValue)
            query = query.Where(s => s.Device != null && s.Device.DeviceType == deviceType.Value);
        if (status.HasValue)
            query = query.Where(s => s.Status == status.Value);
        if (fromUtc.HasValue)
            query = query.Where(s => s.StartTimeUtc >= fromUtc.Value);
        if (toUtc.HasValue)
            query = query.Where(s => s.StartTimeUtc <= toUtc.Value);
        return query;
    }
}
