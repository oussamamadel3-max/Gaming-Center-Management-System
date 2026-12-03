using Application.Common.Security;
using Application.Dtos.Dashboard;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Enums;

namespace Application.Services.Dashboard;

public class DashboardService : IDashboardService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly CenterScopeGate _centerScopeGate;

    public DashboardService(IUnitOfWork unitOfWork, CenterScopeGate centerScopeGate)
    {
        _unitOfWork = unitOfWork;
        _centerScopeGate = centerScopeGate;
    }

    public async Task<DashboardDto> GetDashboardAsync(CancellationToken cancellationToken = default)
    {
        var centerId = _centerScopeGate.RequireCenterId();
        var now = DateTimeOffset.UtcNow;
        var startOfDay = new DateTimeOffset(now.Year, now.Month, now.Day, 0, 0, 0, TimeSpan.Zero);

        var devices = await _unitOfWork.Devices.GetDevicesByCenterAsync(centerId, null, cancellationToken);
        var activeSessions = await _unitOfWork.GamingSessions.GetActiveSessionsByCenterAsync(centerId, cancellationToken);
        var completedToday = await _unitOfWork.GamingSessions.GetCompletedInRangeAsync(centerId, startOfDay, now, cancellationToken);
        var salesToday = await _unitOfWork.Sales.GetByCenterInRangeAsync(centerId, startOfDay, now, cancellationToken);
        var purchasesToday = await _unitOfWork.Purchases.GetByCenterInRangeAsync(centerId, startOfDay, now, cancellationToken);
        var expensesToday = await _unitOfWork.Expenses.GetByCenterInRangeAsync(centerId, startOfDay, now, null, cancellationToken);

        return new DashboardDto
        {
            ServerUtcNow = now,
            AvailableDevices = devices.Count(d => d.Status == DeviceStatus.Available),
            BusyDevices = devices.Count(d => d.Status == DeviceStatus.Busy),
            MaintenanceDevices = devices.Count(d => d.Status == DeviceStatus.Maintenance),
            DisabledDevices = devices.Count(d => d.Status == DeviceStatus.Disabled),
            ActiveSessions = activeSessions.Count,
            TodayPlayRevenue = completedToday.Sum(s => s.ManualPlayCost ?? 0),
            TodaySalesRevenue = salesToday.Sum(s => s.TotalAmount),
            TodayPurchases = purchasesToday.Sum(p => p.TotalPaidAmount),
            TodayExpenses = expensesToday.Sum(e => e.Amount)
        };
    }
}
