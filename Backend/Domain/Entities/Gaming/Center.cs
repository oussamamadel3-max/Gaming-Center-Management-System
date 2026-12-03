using Domain.Common;
using Domain.Interfaces;

namespace Domain.Entities.Gaming;

public class Center : BaseEntity, IAuditableEntity
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string CenterName { get; set; } = string.Empty;
    public bool IsActive { get; set; } = true;
    public DateTimeOffset CreatedAtUtc { get; set; } = DateTimeOffset.UtcNow;

    public ICollection<Device> Devices { get; set; } = new List<Device>();
    public ICollection<GamingSession> GamingSessions { get; set; } = new List<GamingSession>();
    public ICollection<Sale> Sales { get; set; } = new List<Sale>();
    public ICollection<Purchase> Purchases { get; set; } = new List<Purchase>();
    public ICollection<OperationalExpense> OperationalExpenses { get; set; } = new List<OperationalExpense>();

    public long GetPrimaryKey() => AuditPrimaryKey.FromGuid(Id);
    public Guid? GetPrimaryGuid() => Id;
}
