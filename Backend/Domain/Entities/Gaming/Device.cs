using Domain.Common;
using Domain.Enums;
using Domain.Interfaces;

namespace Domain.Entities.Gaming;

public class Device : BaseEntity, IAuditableEntity
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CenterId { get; set; }
    public string Name { get; set; } = string.Empty;
    public DeviceType DeviceType { get; set; }
    public decimal IndicativeHourlyRate { get; set; }
    public DeviceStatus Status { get; set; } = DeviceStatus.Available;
    public DateTimeOffset CreatedAtUtc { get; set; } = DateTimeOffset.UtcNow;

    public Center? Center { get; set; }
    public ICollection<GamingSession> GamingSessions { get; set; } = new List<GamingSession>();

    public long GetPrimaryKey() => AuditPrimaryKey.FromGuid(Id);
    public Guid? GetPrimaryGuid() => Id;
}
