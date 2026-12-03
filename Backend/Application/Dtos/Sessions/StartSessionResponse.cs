namespace Application.Dtos.Sessions;

public class StartSessionResponse
{
    public Guid SessionId { get; set; }
    public Guid DeviceId { get; set; }
    public string DeviceName { get; set; } = string.Empty;
    public DateTimeOffset StartTimeUtc { get; set; }
    public DateTimeOffset ServerUtcNow { get; set; }
    public decimal IndicativeHourlyRate { get; set; }
}
