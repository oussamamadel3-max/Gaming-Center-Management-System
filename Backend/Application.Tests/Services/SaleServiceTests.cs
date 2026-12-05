using Application.Common.Security;
using Application.Dtos.Sales;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Services.Sales;
using Domain.Entities.Gaming;
using Domain.Enums;
using Moq;

namespace Application.Tests.Services;

public class SaleServiceTests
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
    public async Task CreateAsync_EmptyItems_ThrowsBadRequestException()
    {
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        var svc = new SaleService(uow.Object, CreateGate(Guid.NewGuid()));

        await Assert.ThrowsAsync<BadRequestException>(() => svc.CreateAsync(new CreateSaleRequest { Items = new() }));
    }

    [Fact]
    public async Task CreateAsync_NonPositiveQuantity_ThrowsBadRequestException()
    {
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        var svc = new SaleService(uow.Object, CreateGate(Guid.NewGuid()));

        var req = new CreateSaleRequest
        {
            Items = new() { new SaleItemRequest { ItemName = "Pepsi", Category = SaleItemCategory.ColdDrinks, Quantity = 0, UnitPrice = 2m } }
        };

        await Assert.ThrowsAsync<BadRequestException>(() => svc.CreateAsync(req));
    }

    [Fact]
    public async Task CreateAsync_NegativeUnitPrice_ThrowsBadRequestException()
    {
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        var svc = new SaleService(uow.Object, CreateGate(Guid.NewGuid()));

        var req = new CreateSaleRequest
        {
            Items = new() { new SaleItemRequest { ItemName = "Pepsi", Category = SaleItemCategory.ColdDrinks, Quantity = 1, UnitPrice = -1m } }
        };

        await Assert.ThrowsAsync<BadRequestException>(() => svc.CreateAsync(req));
    }

    [Fact]
    public async Task CreateAsync_LinkedToCompletedSession_ThrowsConflictException()
    {
        var centerId = Guid.NewGuid();
        var sessionId = Guid.NewGuid();

        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetByIdForCenterAsync(sessionId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new GamingSession { Id = sessionId, CenterId = centerId, Status = SessionStatus.Completed });

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);

        var svc = new SaleService(uow.Object, CreateGate(centerId));
        var req = new CreateSaleRequest
        {
            GamingSessionId = sessionId,
            Items = new() { new SaleItemRequest { ItemName = "Tea", Category = SaleItemCategory.HotDrinks, Quantity = 1, UnitPrice = 1m } }
        };

        await Assert.ThrowsAsync<ConflictException>(() => svc.CreateAsync(req));
    }

    [Fact]
    public async Task CreateAsync_LinkedToOtherCenterSession_ThrowsForbiddenException()
    {
        var centerId = Guid.NewGuid();
        var otherCenterId = Guid.NewGuid();
        var sessionId = Guid.NewGuid();

        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetByIdForCenterAsync(sessionId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new GamingSession { Id = sessionId, CenterId = otherCenterId, Status = SessionStatus.Active });

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);

        var svc = new SaleService(uow.Object, CreateGate(centerId));
        var req = new CreateSaleRequest
        {
            GamingSessionId = sessionId,
            Items = new() { new SaleItemRequest { ItemName = "Tea", Category = SaleItemCategory.HotDrinks, Quantity = 1, UnitPrice = 1m } }
        };

        await Assert.ThrowsAsync<ForbiddenException>(() => svc.CreateAsync(req));
    }

    [Fact]
    public async Task CreateAsync_IndependentSale_ComputesTotalAndSaves()
    {
        var centerId = Guid.NewGuid();
        var sales = new Mock<ISaleRepository>();
        sales.Setup(r => r.NextSaleNumberAsync(centerId, It.IsAny<CancellationToken>())).ReturnsAsync(42);

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.Sales).Returns(sales.Object);

        var svc = new SaleService(uow.Object, CreateGate(centerId));
        var dto = await svc.CreateAsync(new CreateSaleRequest
        {
            Items = new()
            {
                new SaleItemRequest { ItemName = "Pepsi", Category = SaleItemCategory.ColdDrinks, Quantity = 2, UnitPrice = 1.50m },
                new SaleItemRequest { ItemName = "Chips", Category = SaleItemCategory.Snacks, Quantity = 1, UnitPrice = 2.00m }
            }
        });

        Assert.Equal(42, dto.SaleNumber);
        Assert.Null(dto.GamingSessionId);
        Assert.Equal(5.00m, dto.TotalAmount);
        Assert.Equal(2, dto.Items.Count);
        uow.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }
}
