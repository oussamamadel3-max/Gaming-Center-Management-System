using Domain.Enums;

namespace Application.Dtos.Sessions;

public class ActiveSessionDto
{
    public Guid SessionId { get; set; }
    public Guid DeviceId { get; set; }
    public string DeviceName { get; set; } = string.Empty;
    public DeviceType DeviceType { get; set; }
    public DateTimeOffset StartTimeUtc { get; set; }
    public DateTimeOffset ServerUtcNow { get; set; }
    public TimeSpan Elapsed => ServerUtcNow - StartTimeUtc;
    public decimal IndicativeHourlyRate { get; set; }
}
