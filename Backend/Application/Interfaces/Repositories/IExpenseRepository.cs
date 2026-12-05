using Domain.Entities.Gaming;
using Domain.Enums;

namespace Application.Interfaces.Repositories;

public interface IExpenseRepository : IRepository<OperationalExpense>
{
    Task<OperationalExpense?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<OperationalExpense?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<OperationalExpense>> GetByCenterInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, ExpenseCategory? category = null, CancellationToken cancellationToken = default);

    /// <summary>One page of expenses in the range, newest first. The count is the full filtered range.</summary>
    Task<(IReadOnlyList<OperationalExpense> Items, int TotalCount)> GetPageByCenterInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, ExpenseCategory? category, int skip, int take, CancellationToken cancellationToken = default);
}
