using Application.Common.Results;
using Application.Dtos.Devices;

namespace Application.Interfaces.Services;

public interface IDeviceService
{
    Task<DeviceDto> CreateAsync(CreateDeviceRequest request, CancellationToken cancellationToken = default);
    Task<DeviceDto> UpdateAsync(Guid id, UpdateDeviceRequest request, CancellationToken cancellationToken = default);
    Task<DeviceDto> ChangeStatusAsync(Guid id, ChangeDeviceStatusRequest request, CancellationToken cancellationToken = default);
    Task<DeviceDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<DeviceDto>> ListAsync(DeviceFilter? filter = null, CancellationToken cancellationToken = default);
}
