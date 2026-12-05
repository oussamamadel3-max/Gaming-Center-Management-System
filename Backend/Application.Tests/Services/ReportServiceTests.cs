using Application.Common.Security;
using Application.Dtos.Reports;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Services.Reports;
using Domain.Entities.Gaming;
using Domain.Enums;
using Moq;

namespace Application.Tests.Services;

public class ReportServiceTests
{
    private static CenterScopeGate CreateGate(Guid centerId)
    {
        var user = new Mock<ICurrentUser>();
        user.SetupGet(u => u.IsAuthenticated).Returns(true);
        user.SetupGet(u => u.IsServiceProvider).Returns(false);
        user.SetupGet(u => u.CenterId).Returns(centerId);
        return new CenterScopeGate(user.Object);
    }

    [Fact]
    public async Task GetProfitReportAsync_ComputesNetProfitFormula_Correctly()
    {
        var centerId = Guid.NewGuid();
        var now = DateTimeOffset.UtcNow;
        var from = now.AddDays(-7);

        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetCompletedInRangeAsync(centerId, from, now, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[]
            {
                new GamingSession { ManualPlayCost = 100m },
                new GamingSession { ManualPlayCost = 50m }
            });

        var sales = new Mock<ISaleRepository>();
        sales.Setup(r => r.GetHeadersByCenterInRangeAsync(centerId, from, now, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[] { new Sale { TotalAmount = 75m } });

        var purchases = new Mock<IPurchaseRepository>();
        purchases.Setup(r => r.GetByCenterInRangeAsync(centerId, from, now, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[] { new Purchase { TotalPaidAmount = 40m } });

        var expenses = new Mock<IExpenseRepository>();
        expenses.Setup(r => r.GetByCenterInRangeAsync(centerId, from, now, null, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[] { new OperationalExpense { Amount = 30m } });

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);
        uow.SetupGet(u => u.Sales).Returns(sales.Object);
        uow.SetupGet(u => u.Purchases).Returns(purchases.Object);
        uow.SetupGet(u => u.Expenses).Returns(expenses.Object);

        var svc = new ReportService(uow.Object, CreateGate(centerId));
        var profit = await svc.GetProfitReportAsync(new DateRangeRequest { FromUtc = from, ToUtc = now });

        Assert.Equal(150m, profit.PlayRevenue);
        Assert.Equal(75m, profit.SalesRevenue);
        Assert.Equal(225m, profit.TotalIncome);
        Assert.Equal(40m, profit.TotalPurchases);
        Assert.Equal(30m, profit.TotalExpenses);
        Assert.Equal(70m, profit.TotalOutgoings);
        Assert.Equal(155m, profit.NetProfit);
    }

    [Fact]
    public async Task GetLedgerAsync_TypeFilter_FiltersEntriesButPreservesAllFourSubTotals()
    {
        var centerId = Guid.NewGuid();
        var now = DateTimeOffset.UtcNow;
        var from = now.AddDays(-7);

        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetCompletedInRangeAsync(centerId, from, now, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[] { new GamingSession { Id = Guid.NewGuid(), StartTimeUtc = from, EndTimeUtc = now, ManualPlayCost = 80m } });

        var sales = new Mock<ISaleRepository>();
        sales.Setup(r => r.GetHeadersByCenterInRangeAsync(centerId, from, now, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[] { new Sale { Id = Guid.NewGuid(), SaleNumber = 1, SaleDateTimeUtc = now, TotalAmount = 20m } });

        var purchases = new Mock<IPurchaseRepository>();
        purchases.Setup(r => r.GetByCenterInRangeAsync(centerId, from, now, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[] { new Purchase { Id = Guid.NewGuid(), ItemName = "Stock", PurchaseDateTimeUtc = now, TotalPaidAmount = 15m } });

        var expenses = new Mock<IExpenseRepository>();
        expenses.Setup(r => r.GetByCenterInRangeAsync(centerId, from, now, null, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[] { new OperationalExpense { Id = Guid.NewGuid(), Category = ExpenseCategory.Electricity, ExpenseDateTimeUtc = now, Amount = 10m } });

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);
        uow.SetupGet(u => u.Sales).Returns(sales.Object);
        uow.SetupGet(u => u.Purchases).Returns(purchases.Object);
        uow.SetupGet(u => u.Expenses).Returns(expenses.Object);

        var svc = new ReportService(uow.Object, CreateGate(centerId));
        var ledger = await svc.GetLedgerAsync(new LedgerRequest
        {
            FromUtc = from,
            ToUtc = now,
            Type = LedgerTransactionType.SalesIncome
        });

        Assert.Single(ledger.Entries);
        Assert.Equal(LedgerTransactionType.SalesIncome, ledger.Entries[0].Type);
        Assert.Equal(80m, ledger.TotalPlaySessionIncome);
        Assert.Equal(20m, ledger.TotalSalesIncome);
        Assert.Equal(15m, ledger.TotalPurchases);
        Assert.Equal(10m, ledger.TotalOperationalExpenses);
        Assert.Equal(75m, ledger.NetProfit);
    }

    [Fact]
    public async Task GetSessionReportAsync_UsesIncludedDevices_WithoutNPlusOneLookup()
    {
        var centerId = Guid.NewGuid();
        var now = DateTimeOffset.UtcNow;
        var from = now.AddDays(-1);
        var devId = Guid.NewGuid();
        var dev = new Device { Id = devId, Name = "PS5-1", DeviceType = DeviceType.PlayStation };

        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetCompletedInRangeAsync(centerId, from, now, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[]
            {
                new GamingSession { DeviceId = devId, Device = dev, StartTimeUtc = from, EndTimeUtc = from.AddHours(1), ManualPlayCost = 10m },
                new GamingSession { DeviceId = devId, Device = dev, StartTimeUtc = from.AddHours(2), EndTimeUtc = from.AddHours(3), ManualPlayCost = 15m }
            });

        var devices = new Mock<IDeviceRepository>();
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);
        uow.SetupGet(u => u.Devices).Returns(devices.Object);

        var svc = new ReportService(uow.Object, CreateGate(centerId));
        var report = await svc.GetSessionReportAsync(new DateRangeRequest { FromUtc = from, ToUtc = now });

        Assert.Equal(2, report.SessionCount);
        Assert.Equal(25m, report.TotalPlayRevenue);
        Assert.Equal(TimeSpan.FromHours(2), report.TotalPlayTime);
        Assert.Single(report.ByDevice);
        Assert.Equal("PS5-1", report.ByDevice[0].DeviceName);
        devices.Verify(r => r.GetByIdForCenterAsync(It.IsAny<Guid>(), It.IsAny<Guid>(), It.IsAny<CancellationToken>()), Times.Never);
    }

    [Fact]
    public async Task GetSessionReportAsync_InvalidRange_ThrowsBadRequestException()
    {
        var now = DateTimeOffset.UtcNow;
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        var svc = new ReportService(uow.Object, CreateGate(Guid.NewGuid()));

        await Assert.ThrowsAsync<BadRequestException>(() => svc.GetSessionReportAsync(new DateRangeRequest
        {
            FromUtc = now,
            ToUtc = now.AddMinutes(-5)
        }));
    }
}
