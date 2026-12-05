using Application.Common.Security;
using Application.Dtos.Reports;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Enums;

namespace Application.Services.Reports;

public class ReportService : IReportService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly CenterScopeGate _centerScopeGate;

    public ReportService(IUnitOfWork unitOfWork, CenterScopeGate centerScopeGate)
    {
        _unitOfWork = unitOfWork;
        _centerScopeGate = centerScopeGate;
    }

    /// <summary>
    /// Builds the completed gaming-sessions report for the current center within the requested date range.
    /// </summary>
    public async Task<SessionReportDto> GetSessionReportAsync(DateRangeRequest request, CancellationToken cancellationToken = default)
    {
        EnsureRange(request);
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var sessions = await _unitOfWork.GamingSessions.GetCompletedInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);

        // GetCompletedInRangeAsync eager-loads Device; only fall back to a single center-wide lookup if any navigation is null.
        Dictionary<Guid, Domain.Entities.Gaming.Device>? fallbackDevices = null;
        if (sessions.Any(s => s.Device is null))
        {
            var devices = await _unitOfWork.Devices.GetDevicesByCenterAsync(centerId, null, cancellationToken);
            fallbackDevices = devices.ToDictionary(d => d.Id);
        }

        Domain.Entities.Gaming.Device? ResolveDevice(Domain.Entities.Gaming.GamingSession session)
            => session.Device ?? fallbackDevices?.GetValueOrDefault(session.DeviceId);

        var byDevice = sessions
            .GroupBy(s => s.DeviceId)
            .Select(group =>
            {
                var device = ResolveDevice(group.First());
                return new SessionRevenueByDeviceDto
                {
                    DeviceId = group.Key,
                    DeviceName = device?.Name ?? string.Empty,
                    SessionCount = group.Count(),
                    Revenue = group.Sum(s => s.ManualPlayCost ?? 0)
                };
            })
            .ToList();

        var byDeviceType = sessions
            .GroupBy(s => ResolveDevice(s)?.DeviceType ?? DeviceType.PC)
            .Select(g => new SessionRevenueByDeviceTypeDto
            {
                DeviceType = g.Key,
                SessionCount = g.Count(),
                Revenue = g.Sum(s => s.ManualPlayCost ?? 0)
            })
            .ToList();

        return new SessionReportDto
        {
            SessionCount = sessions.Count,
            TotalPlayTime = sessions.Aggregate(TimeSpan.Zero, (acc, s) =>
                acc + ((s.EndTimeUtc ?? s.StartTimeUtc) - s.StartTimeUtc)),
            TotalPlayRevenue = sessions.Sum(s => s.ManualPlayCost ?? 0),
            ByDevice = byDevice,
            ByDeviceType = byDeviceType
        };
    }

    public async Task<SalesReportDto> GetSalesReportAsync(DateRangeRequest request, CancellationToken cancellationToken = default)
    {
        EnsureRange(request);
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var sales = await _unitOfWork.Sales.GetByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);

        var items = sales.SelectMany(s => s.Items ?? Enumerable.Empty<Domain.Entities.Gaming.SaleItem>()).ToList();

        return new SalesReportDto
        {
            TotalSales = sales.Sum(s => s.TotalAmount),
            SessionLinkedSales = sales.Where(s => s.GamingSessionId.HasValue).Sum(s => s.TotalAmount),
            IndependentSales = sales.Where(s => !s.GamingSessionId.HasValue).Sum(s => s.TotalAmount),
            ByItem = items
                .GroupBy(i => i.ItemName)
                .Select(g => new SalesByItemDto
                {
                    ItemName = g.Key,
                    Quantity = g.Sum(x => x.Quantity),
                    TotalAmount = g.Sum(x => x.LineTotal)
                })
                .OrderByDescending(x => x.TotalAmount)
                .ToList(),
            ByCategory = items
                .GroupBy(i => i.Category)
                .Select(g => new SalesByCategoryDto
                {
                    Category = g.Key,
                    TotalAmount = g.Sum(x => x.LineTotal)
                })
                .ToList()
        };
    }

    public async Task<OutgoingsReportDto> GetOutgoingsReportAsync(DateRangeRequest request, CancellationToken cancellationToken = default)
    {
        EnsureRange(request);
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var purchases = await _unitOfWork.Purchases.GetByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);
        var expenses = await _unitOfWork.Expenses.GetByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, null, cancellationToken);

        return new OutgoingsReportDto
        {
            TotalPurchases = purchases.Sum(p => p.TotalPaidAmount),
            TotalExpenses = expenses.Sum(e => e.Amount),
            PurchasesByCategory = purchases
                .GroupBy(p => p.Category)
                .Select(g => new PurchasesByCategoryDto { Category = g.Key, TotalAmount = g.Sum(x => x.TotalPaidAmount) })
                .ToList(),
            ExpensesByCategory = expenses
                .GroupBy(e => e.Category)
                .Select(g => new ExpensesByCategoryDto { Category = g.Key, TotalAmount = g.Sum(x => x.Amount) })
                .ToList()
        };
    }

    public async Task<ProfitReportDto> GetProfitReportAsync(DateRangeRequest request, CancellationToken cancellationToken = default)
    {
        EnsureRange(request);
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);

        var sessions = await _unitOfWork.GamingSessions.GetCompletedInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);
        var sales = await _unitOfWork.Sales.GetHeadersByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);
        var purchases = await _unitOfWork.Purchases.GetByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);
        var expenses = await _unitOfWork.Expenses.GetByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, null, cancellationToken);

        return new ProfitReportDto
        {
            PlayRevenue = sessions.Sum(s => s.ManualPlayCost ?? 0),
            SalesRevenue = sales.Sum(s => s.TotalAmount),
            TotalPurchases = purchases.Sum(p => p.TotalPaidAmount),
            TotalExpenses = expenses.Sum(e => e.Amount)
        };
    }

    public async Task<LedgerDto> GetLedgerAsync(LedgerRequest request, CancellationToken cancellationToken = default)
    {
        if (request.ToUtc < request.FromUtc)
            throw new BadRequestException("تاريخ النهاية يجب أن يكون بعد أو يساوي تاريخ البداية.");

        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);

        var sessions = await _unitOfWork.GamingSessions.GetCompletedInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);
        var sales = await _unitOfWork.Sales.GetHeadersByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);
        var purchases = await _unitOfWork.Purchases.GetByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, cancellationToken);
        var expenses = await _unitOfWork.Expenses.GetByCenterInRangeAsync(centerId, request.FromUtc, request.ToUtc, null, cancellationToken);

        var entries = new List<LedgerEntryDto>();

        entries.AddRange(sessions.Select(s => new LedgerEntryDto
        {
            Id = s.Id,
            DateUtc = s.EndTimeUtc ?? s.StartTimeUtc,
            Type = LedgerTransactionType.PlaySessionIncome,
            Amount = s.ManualPlayCost ?? 0,
            Description = s.Device is not null ? $"جلسة لعب - {s.Device.Name}" : "جلسة لعب"
        }));

        entries.AddRange(sales.Select(s => new LedgerEntryDto
        {
            Id = s.Id,
            DateUtc = s.SaleDateTimeUtc,
            Type = LedgerTransactionType.SalesIncome,
            Amount = s.TotalAmount,
            Description = $"عملية بيع رقم {s.SaleNumber}"
        }));

        entries.AddRange(purchases.Select(p => new LedgerEntryDto
        {
            Id = p.Id,
            DateUtc = p.PurchaseDateTimeUtc,
            Type = LedgerTransactionType.Purchase,
            Amount = p.TotalPaidAmount,
            Description = string.IsNullOrWhiteSpace(p.Description) ? p.ItemName : $"{p.ItemName} - {p.Description}"
        }));

        entries.AddRange(expenses.Select(e => new LedgerEntryDto
        {
            Id = e.Id,
            DateUtc = e.ExpenseDateTimeUtc,
            Type = LedgerTransactionType.OperationalExpense,
            Amount = e.Amount,
            Description = string.IsNullOrWhiteSpace(e.Description) ? e.Category.ToString() : e.Description
        }));

        var filteredEntries = request.Type.HasValue
            ? entries.Where(e => e.Type == request.Type.Value)
            : entries;

        return new LedgerDto
        {
            Entries = filteredEntries.OrderByDescending(e => e.DateUtc).ToList(),
            TotalPlaySessionIncome = sessions.Sum(s => s.ManualPlayCost ?? 0),
            TotalSalesIncome = sales.Sum(s => s.TotalAmount),
            TotalPurchases = purchases.Sum(p => p.TotalPaidAmount),
            TotalOperationalExpenses = expenses.Sum(e => e.Amount)
        };
    }

    private static void EnsureRange(DateRangeRequest request)
    {
        if (request.ToUtc < request.FromUtc)
            throw new BadRequestException("تاريخ النهاية يجب أن يكون بعد أو يساوي تاريخ البداية.");
    }
}
