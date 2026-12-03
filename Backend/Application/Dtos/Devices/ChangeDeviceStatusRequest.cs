using Domain.Enums;

namespace Application.Dtos.Devices;

public class ChangeDeviceStatusRequest
{
    public DeviceStatus Status { get; set; }
}
