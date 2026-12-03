using Domain.Common;
using Domain.Interfaces;

namespace Domain.Entities.Gaming;

public class Sale : BaseEntity, IAuditableEntity
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CenterId { get; set; }
    public long SaleNumber { get; set; }
    public Guid? GamingSessionId { get; set; }
    public DateTimeOffset SaleDateTimeUtc { get; set; } = DateTimeOffset.UtcNow;
    public decimal TotalAmount { get; set; }

    public Center? Center { get; set; }
    public GamingSession? GamingSession { get; set; }
    public ICollection<SaleItem> Items { get; set; } = new List<SaleItem>();

    public long GetPrimaryKey() => AuditPrimaryKey.FromGuid(Id);
    public Guid? GetPrimaryGuid() => Id;
}
