using Application.Common.Paging;
using Application.Common.Security;
using Application.Dtos.Expenses;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Entities.Gaming;
using Domain.Enums;
using Mapster;

namespace Application.Services.Expenses;

public class ExpenseService : IExpenseService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly CenterScopeGate _centerScopeGate;

    public ExpenseService(IUnitOfWork unitOfWork, CenterScopeGate centerScopeGate)
    {
        _unitOfWork = unitOfWork;
        _centerScopeGate = centerScopeGate;
    }

    public async Task<ExpenseDto> CreateAsync(CreateExpenseRequest request, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);

        if (request.Amount <= 0)
            throw new BadRequestException("مبلغ المصروف يجب أن يكون أكبر من صفر.");

        var expense = new OperationalExpense
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            Category = request.Category,
            Amount = request.Amount,
            ExpenseDateTimeUtc = request.ExpenseDateTimeUtc ?? DateTimeOffset.UtcNow,
            Description = request.Description?.Trim(),
            CreatedAt = DateTimeOffset.UtcNow
        };

        _unitOfWork.Expenses.Add(expense);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        return expense.Adapt<ExpenseDto>();
    }

    public async Task<ExpenseDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var expense = await _unitOfWork.Expenses.GetByIdForCenterAsync(id, centerId, cancellationToken)
            ?? throw new NotFoundException("المصروف التشغيلي", id);
        return expense.Adapt<ExpenseDto>();
    }

    /// <inheritdoc />
    public async Task<PagedResult<ExpenseDto>> ListAsync(
        DateTimeOffset? fromUtc,
        DateTimeOffset? toUtc,
        ExpenseCategory? category,
        PageRequest page,
        CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var from = fromUtc ?? DateTimeOffset.UtcNow.AddDays(-30);
        var to = toUtc ?? DateTimeOffset.UtcNow;
        var (items, total) = await _unitOfWork.Expenses.GetPageByCenterInRangeAsync(centerId, from, to, category, page.Skip, page.PageSize, cancellationToken);
        return PagedResult<ExpenseDto>.Create(items.Select(e => e.Adapt<ExpenseDto>()).ToList(), total, page);
    }
}
