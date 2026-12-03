using Domain.Enums;

namespace Application.Dtos.Devices;

public class UpdateDeviceRequest
{
    public string Name { get; set; } = string.Empty;
    public DeviceType DeviceType { get; set; }
    public decimal IndicativeHourlyRate { get; set; }
}
