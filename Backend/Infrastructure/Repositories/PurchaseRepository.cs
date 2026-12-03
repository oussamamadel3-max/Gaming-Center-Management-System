using Application.Interfaces.Repositories;
using Domain.Entities.Gaming;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace Infrastructure.Repositories;

public class PurchaseRepository : Repository<Purchase>, IPurchaseRepository
{
    public PurchaseRepository(AppDbContext context) : base(context)
    {
    }

    public Task<Purchase?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking().FirstOrDefaultAsync(p => p.Id == id, cancellationToken);

    public Task<Purchase?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking().FirstOrDefaultAsync(p => p.Id == id && p.CenterId == centerId, cancellationToken);

    public async Task<IReadOnlyList<Purchase>> GetByCenterInRangeAsync(
        Guid centerId,
        DateTimeOffset fromUtc,
        DateTimeOffset toUtc,
        CancellationToken cancellationToken = default)
        => await DbSet.AsNoTracking()
            .Where(p => p.CenterId == centerId
                        && p.PurchaseDateTimeUtc >= fromUtc
                        && p.PurchaseDateTimeUtc <= toUtc)
            .OrderByDescending(p => p.PurchaseDateTimeUtc)
            .ToListAsync(cancellationToken);
}
