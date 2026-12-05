using Application.Common.Paging;
using Application.Dtos.Expenses;
using Domain.Enums;

namespace Application.Interfaces.Services;

public interface IExpenseService
{
    Task<ExpenseDto> CreateAsync(CreateExpenseRequest request, CancellationToken cancellationToken = default);
    Task<ExpenseDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);

    /// <summary>One page of expenses in the UTC range. The default range is the last 30 days.</summary>
    Task<PagedResult<ExpenseDto>> ListAsync(DateTimeOffset? fromUtc, DateTimeOffset? toUtc, ExpenseCategory? category, PageRequest page, CancellationToken cancellationToken = default);
}
