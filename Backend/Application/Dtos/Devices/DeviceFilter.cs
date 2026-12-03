using Domain.Enums;

namespace Application.Dtos.Devices;

public class DeviceFilter
{
    public DeviceStatus? Status { get; set; }
    public DeviceType? DeviceType { get; set; }
    public string? Search { get; set; }
}
