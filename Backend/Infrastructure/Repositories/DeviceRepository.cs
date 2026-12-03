using Application.Interfaces.Repositories;
using Domain.Entities.Gaming;
using Domain.Enums;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace Infrastructure.Repositories;

public class DeviceRepository : Repository<Device>, IDeviceRepository
{
    public DeviceRepository(AppDbContext context) : base(context)
    {
    }

    public Task<Device?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking().FirstOrDefaultAsync(d => d.Id == id, cancellationToken);

    public Task<Device?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking().FirstOrDefaultAsync(d => d.Id == id && d.CenterId == centerId, cancellationToken);

    public async Task<IReadOnlyList<Device>> GetDevicesByCenterAsync(
        Guid centerId,
        DeviceStatus? status = null,
        CancellationToken cancellationToken = default)
    {
        var query = DbSet.AsNoTracking().Where(d => d.CenterId == centerId);
        if (status.HasValue)
            query = query.Where(d => d.Status == status.Value);

        return await query.OrderBy(d => d.Name).ToListAsync(cancellationToken);
    }

    public Task<bool> ExistsDeviceNameAsync(
        Guid centerId,
        string name,
        Guid? excludeId = null,
        CancellationToken cancellationToken = default)
    {
        var query = DbSet.AsNoTracking().Where(d => d.CenterId == centerId && d.Name == name);
        if (excludeId.HasValue)
            query = query.Where(d => d.Id != excludeId.Value);

        return query.AnyAsync(cancellationToken);
    }
}
