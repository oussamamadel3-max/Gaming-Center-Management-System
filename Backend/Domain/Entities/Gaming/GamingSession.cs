using Domain.Common;
using Domain.Enums;
using Domain.Interfaces;

namespace Domain.Entities.Gaming;

public class GamingSession : BaseEntity, IAuditableEntity
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CenterId { get; set; }
    public Guid DeviceId { get; set; }
    public DateTimeOffset StartTimeUtc { get; set; }
    public DateTimeOffset? EndTimeUtc { get; set; }
    public decimal? ManualPlayCost { get; set; }
    public SessionStatus Status { get; set; } = SessionStatus.Active;

    public Center? Center { get; set; }
    public Device? Device { get; set; }
    public ICollection<Sale> Sales { get; set; } = new List<Sale>();

    public long GetPrimaryKey() => AuditPrimaryKey.FromGuid(Id);
    public Guid? GetPrimaryGuid() => Id;
}
