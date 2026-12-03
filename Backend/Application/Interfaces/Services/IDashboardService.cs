using Application.Dtos.Dashboard;

namespace Application.Interfaces.Services;

public interface IDashboardService
{
    Task<DashboardDto> GetDashboardAsync(DashboardRequest request, CancellationToken cancellationToken = default);
}
