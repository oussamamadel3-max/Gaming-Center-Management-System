using Domain.Enums;

namespace Application.Dtos.Devices;

public class CreateDeviceRequest
{
    public string Name { get; set; } = string.Empty;
    public DeviceType DeviceType { get; set; }
    public decimal IndicativeHourlyRate { get; set; }
    public DeviceStatus Status { get; set; } = DeviceStatus.Available;
}
