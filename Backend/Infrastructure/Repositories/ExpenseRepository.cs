using Application.Interfaces.Repositories;
using Domain.Entities.Gaming;
using Domain.Enums;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace Infrastructure.Repositories;

public class ExpenseRepository : Repository<OperationalExpense>, IExpenseRepository
{
    public ExpenseRepository(AppDbContext context) : base(context)
    {
    }

    public Task<OperationalExpense?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking().FirstOrDefaultAsync(e => e.Id == id, cancellationToken);

    public Task<OperationalExpense?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking().FirstOrDefaultAsync(e => e.Id == id && e.CenterId == centerId, cancellationToken);

    public async Task<IReadOnlyList<OperationalExpense>> GetByCenterInRangeAsync(
        Guid centerId,
        DateTimeOffset fromUtc,
        DateTimeOffset toUtc,
        ExpenseCategory? category = null,
        CancellationToken cancellationToken = default)
    {
        var query = DbSet.AsNoTracking()
            .Where(e => e.CenterId == centerId
                        && e.ExpenseDateTimeUtc >= fromUtc
                        && e.ExpenseDateTimeUtc <= toUtc);

        if (category.HasValue)
            query = query.Where(e => e.Category == category.Value);

        return await query.OrderByDescending(e => e.ExpenseDateTimeUtc).ToListAsync(cancellationToken);
    }

    /// <inheritdoc />
    public async Task<(IReadOnlyList<OperationalExpense> Items, int TotalCount)> GetPageByCenterInRangeAsync(
        Guid centerId,
        DateTimeOffset fromUtc,
        DateTimeOffset toUtc,
        ExpenseCategory? category,
        int skip,
        int take,
        CancellationToken cancellationToken = default)
    {
        var filtered = DbSet.AsNoTracking()
            .Where(e => e.CenterId == centerId
                        && e.ExpenseDateTimeUtc >= fromUtc
                        && e.ExpenseDateTimeUtc <= toUtc);
        if (category.HasValue)
            filtered = filtered.Where(e => e.Category == category.Value);

        var total = await filtered.CountAsync(cancellationToken);
        var items = await filtered
            .OrderByDescending(e => e.ExpenseDateTimeUtc)
            .ThenByDescending(e => e.Id)
            .Skip(skip)
            .Take(take)
            .ToListAsync(cancellationToken);
        return (items, total);
    }
}
