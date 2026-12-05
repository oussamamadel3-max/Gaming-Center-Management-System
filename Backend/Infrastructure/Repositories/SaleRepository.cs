using Application.Interfaces.Repositories;
using Domain.Entities.Gaming;
using Domain.Enums;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace Infrastructure.Repositories;

public class SaleRepository : Repository<Sale>, ISaleRepository
{
    public SaleRepository(AppDbContext context) : base(context)
    {
    }

    public Task<Sale?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking()
            .Include(s => s.Items)
            .FirstOrDefaultAsync(s => s.Id == id, cancellationToken);

    public Task<Sale?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking()
            .Include(s => s.Items)
            .FirstOrDefaultAsync(s => s.Id == id && s.CenterId == centerId, cancellationToken);

    public async Task<long> NextSaleNumberAsync(Guid centerId, CancellationToken cancellationToken = default)
    {
        var max = await DbSet.AsNoTracking()
            .Where(s => s.CenterId == centerId)
            .Select(s => (long?)s.SaleNumber)
            .MaxAsync(cancellationToken);

        return (max ?? 0) + 1;
    }

    public async Task<IReadOnlyList<Sale>> GetByCenterInRangeAsync(
        Guid centerId,
        DateTimeOffset fromUtc,
        DateTimeOffset toUtc,
        CancellationToken cancellationToken = default)
        => await DbSet.AsNoTracking()
            .Include(s => s.Items)
            .Where(s => s.CenterId == centerId
                        && s.SaleDateTimeUtc >= fromUtc
                        && s.SaleDateTimeUtc <= toUtc)
            .OrderByDescending(s => s.SaleDateTimeUtc)
            .ToListAsync(cancellationToken);

    /// <inheritdoc />
    public async Task<(IReadOnlyList<Sale> Items, int TotalCount)> GetPageByCenterInRangeAsync(
        Guid centerId,
        DateTimeOffset fromUtc,
        DateTimeOffset toUtc,
        int skip,
        int take,
        CancellationToken cancellationToken = default)
    {
        var filtered = DbSet.AsNoTracking()
            .Where(s => s.CenterId == centerId
                        && s.SaleDateTimeUtc >= fromUtc
                        && s.SaleDateTimeUtc <= toUtc);
        var total = await filtered.CountAsync(cancellationToken);
        var items = await filtered
            .OrderByDescending(s => s.SaleDateTimeUtc)
            .ThenByDescending(s => s.Id)
            .Skip(skip)
            .Take(take)
            .Include(s => s.Items)
            .ToListAsync(cancellationToken);
        return (items, total);
    }

    /// <summary>
    /// Returns sale headers (without joining SaleItems) for summary, profit, ledger, and dashboard queries.
    /// </summary>
    public async Task<IReadOnlyList<Sale>> GetHeadersByCenterInRangeAsync(
        Guid centerId,
        DateTimeOffset fromUtc,
        DateTimeOffset toUtc,
        CancellationToken cancellationToken = default)
        => await DbSet.AsNoTracking()
            .Where(s => s.CenterId == centerId
                        && s.SaleDateTimeUtc >= fromUtc
                        && s.SaleDateTimeUtc <= toUtc)
            .OrderByDescending(s => s.SaleDateTimeUtc)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<(string ItemName, SaleItemCategory Category)>> SuggestItemsAsync(
        Guid centerId,
        string prefix,
        int take = 10,
        CancellationToken cancellationToken = default)
    {
        var normalized = prefix.Trim();
        var query = Context.SaleItems.AsNoTracking()
            .Where(i => i.Sale!.CenterId == centerId);

        if (!string.IsNullOrWhiteSpace(normalized))
            query = query.Where(i => EF.Functions.ILike(i.ItemName, normalized + "%"));

        var rows = await query
            .GroupBy(i => new { i.ItemName, i.Category })
            .OrderByDescending(g => g.Count())
            .ThenBy(g => g.Key.ItemName)
            .Take(take)
            .Select(g => new { g.Key.ItemName, g.Key.Category })
            .ToListAsync(cancellationToken);

        return rows.Select(r => (r.ItemName, r.Category)).ToList();
    }
}

