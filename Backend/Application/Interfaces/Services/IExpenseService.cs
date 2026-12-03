using Application.Dtos.Expenses;
using Domain.Enums;

namespace Application.Interfaces.Services;

public interface IExpenseService
{
    Task<ExpenseDto> CreateAsync(CreateExpenseRequest request, CancellationToken cancellationToken = default);
    Task<ExpenseDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<ExpenseDto>> ListAsync(DateTimeOffset? fromUtc = null, DateTimeOffset? toUtc = null, ExpenseCategory? category = null, CancellationToken cancellationToken = default);
}
