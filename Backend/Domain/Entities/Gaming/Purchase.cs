using Domain.Common;
using Domain.Enums;
using Domain.Interfaces;

namespace Domain.Entities.Gaming;

public class Purchase : BaseEntity, IAuditableEntity
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CenterId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public SaleItemCategory Category { get; set; }
    public decimal TotalPaidAmount { get; set; }
    public DateTimeOffset PurchaseDateTimeUtc { get; set; } = DateTimeOffset.UtcNow;
    public string? Description { get; set; }

    public Center? Center { get; set; }

    public long GetPrimaryKey() => AuditPrimaryKey.FromGuid(Id);
    public Guid? GetPrimaryGuid() => Id;
}
