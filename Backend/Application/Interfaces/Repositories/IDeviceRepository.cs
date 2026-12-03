using Domain.Entities.Gaming;
using Domain.Enums;

namespace Application.Interfaces.Repositories;

public interface IDeviceRepository : IRepository<Device>
{
    Task<Device?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<Device?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<Device>> GetDevicesByCenterAsync(Guid centerId, DeviceStatus? status = null, CancellationToken cancellationToken = default);
    Task<bool> ExistsDeviceNameAsync(Guid centerId, string name, Guid? excludeId = null, CancellationToken cancellationToken = default);
}
