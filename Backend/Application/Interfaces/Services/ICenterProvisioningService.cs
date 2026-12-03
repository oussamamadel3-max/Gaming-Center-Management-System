using Application.Dtos.Centers;

namespace Application.Interfaces.Services;

public interface ICenterProvisioningService
{
    Task<ProvisionCenterResponse> ProvisionCenterAsync(ProvisionCenterRequest request, CancellationToken cancellationToken = default);
}
