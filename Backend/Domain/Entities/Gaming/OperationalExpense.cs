using Domain.Common;
using Domain.Enums;
using Domain.Interfaces;

namespace Domain.Entities.Gaming;

public class OperationalExpense : BaseEntity, IAuditableEntity
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CenterId { get; set; }
    public ExpenseCategory Category { get; set; }
    public decimal Amount { get; set; }
    public DateTimeOffset ExpenseDateTimeUtc { get; set; } = DateTimeOffset.UtcNow;
    public string? Description { get; set; }

    public Center? Center { get; set; }

    public long GetPrimaryKey() => AuditPrimaryKey.FromGuid(Id);
    public Guid? GetPrimaryGuid() => Id;
}
