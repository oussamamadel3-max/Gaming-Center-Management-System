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

    public async Task<DashboardDto> GetDashboardAsync(DashboardRequest request, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var now = DateTimeOffset.UtcNow;

        DateTimeOffset fromUtc;
        DateTimeOffset toUtc;
        if (request.FromUtc.HasValue && request.ToUtc.HasValue)
        {
            fromUtc = request.FromUtc.Value;
            toUtc = request.ToUtc.Value;
        }
        else
        {
            fromUtc = new DateTimeOffset(now.Year, now.Month, now.Day, 0, 0, 0, TimeSpan.Zero);
            toUtc = now;
        }

        // Device status counts and active-session count are always instantaneous (FR-026),
        // regardless of the selected reporting period.
        var devices = await _unitOfWork.Devices.GetDevicesByCenterAsync(centerId, null, cancellationToken);
        var activeSessions = await _unitOfWork.GamingSessions.GetActiveSessionsByCenterAsync(centerId, cancellationToken);

        var completedInPeriod = await _unitOfWork.GamingSessions.GetCompletedInRangeAsync(centerId, fromUtc, toUtc, cancellationToken);
        var salesInPeriod = await _unitOfWork.Sales.GetHeadersByCenterInRangeAsync(centerId, fromUtc, toUtc, cancellationToken);
        var purchasesInPeriod = await _unitOfWork.Purchases.GetByCenterInRangeAsync(centerId, fromUtc, toUtc, cancellationToken);
        var expensesInPeriod = await _unitOfWork.Expenses.GetByCenterInRangeAsync(centerId, fromUtc, toUtc, null, cancellationToken);

        return new DashboardDto
        {
            ServerUtcNow = now,
            FromUtc = fromUtc,
            ToUtc = toUtc,
            AvailableDevices = devices.Count(d => d.Status == DeviceStatus.Available),
            BusyDevices = devices.Count(d => d.Status == DeviceStatus.Busy),
            MaintenanceDevices = devices.Count(d => d.Status == DeviceStatus.Maintenance),
            DisabledDevices = devices.Count(d => d.Status == DeviceStatus.Disabled),
            ActiveSessions = activeSessions.Count,
            CompletedSessionsCount = completedInPeriod.Count,
            SalesCount = salesInPeriod.Count,
            PlayRevenue = completedInPeriod.Sum(s => s.ManualPlayCost ?? 0),
            SalesRevenue = salesInPeriod.Sum(s => s.TotalAmount),
            Purchases = purchasesInPeriod.Sum(p => p.TotalPaidAmount),
            OperationalExpenses = expensesInPeriod.Sum(e => e.Amount)
        };
    }
}
