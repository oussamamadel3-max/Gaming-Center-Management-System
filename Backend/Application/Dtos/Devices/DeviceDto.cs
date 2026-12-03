using Domain.Enums;

namespace Application.Dtos.Devices;

public class DeviceDto
{
    public Guid Id { get; set; }
    public Guid CenterId { get; set; }
    public string Name { get; set; } = string.Empty;
    public DeviceType DeviceType { get; set; }
    public decimal IndicativeHourlyRate { get; set; }
    public DeviceStatus Status { get; set; }
    public DateTimeOffset CreatedAtUtc { get; set; }
}
