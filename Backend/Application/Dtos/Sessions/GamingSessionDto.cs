using Domain.Enums;

namespace Application.Dtos.Sessions;

public class GamingSessionDto
{
    public Guid Id { get; set; }
    public Guid CenterId { get; set; }
    public Guid DeviceId { get; set; }
    public string DeviceName { get; set; } = string.Empty;
    public DeviceType DeviceType { get; set; }
    public DateTimeOffset StartTimeUtc { get; set; }
    public DateTimeOffset? EndTimeUtc { get; set; }
    public decimal? ManualPlayCost { get; set; }
    public SessionStatus Status { get; set; }
    public TimeSpan? Duration => EndTimeUtc.HasValue ? EndTimeUtc.Value - StartTimeUtc : null;
}
