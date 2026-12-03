using Domain.Enums;

namespace Application.Dtos.Expenses;

public class CreateExpenseRequest
{
    public ExpenseCategory Category { get; set; }
    public decimal Amount { get; set; }
    public DateTimeOffset? ExpenseDateTimeUtc { get; set; }
    public string? Description { get; set; }
}
