using Domain.Entities.Gaming;
using Domain.Enums;

namespace Application.Interfaces.Repositories;

public interface IExpenseRepository : IRepository<OperationalExpense>
{
    Task<OperationalExpense?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<OperationalExpense?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<OperationalExpense>> GetByCenterInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, ExpenseCategory? category = null, CancellationToken cancellationToken = default);
}
