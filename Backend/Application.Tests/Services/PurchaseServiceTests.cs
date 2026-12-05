using Application.Common.Security;
using Application.Dtos.Purchases;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Services.Purchases;
using Domain.Entities.Gaming;
using Domain.Enums;
using Moq;

namespace Application.Tests.Services;

public class PurchaseServiceTests
{
    private static CenterScopeGate CreateGate(Guid centerId)
    {
        var user = new Mock<ICurrentUser>();
        user.SetupGet(u => u.IsAuthenticated).Returns(true);
        user.SetupGet(u => u.IsServiceProvider).Returns(false);
        user.SetupGet(u => u.CenterId).Returns(centerId);
        return new CenterScopeGate(user.Object);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-5)]
    public async Task CreateAsync_NonPositiveAmount_ThrowsBadRequestException(decimal amount)
    {
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        var svc = new PurchaseService(uow.Object, CreateGate(Guid.NewGuid()));

        await Assert.ThrowsAsync<BadRequestException>(() => svc.CreateAsync(new CreatePurchaseRequest
        {
            ItemName = "Pepsi Box",
            Category = SaleItemCategory.ColdDrinks,
            TotalPaidAmount = amount
        }));
    }

    [Fact]
    public async Task CreateAsync_ValidPurchase_SavesAndReturnsDto()
    {
        var centerId = Guid.NewGuid();
        var purchases = new Mock<IPurchaseRepository>();
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.Purchases).Returns(purchases.Object);

        var svc = new PurchaseService(uow.Object, CreateGate(centerId));
        var dto = await svc.CreateAsync(new CreatePurchaseRequest
        {
            ItemName = "Coffee Beans",
            Category = SaleItemCategory.HotDrinks,
            TotalPaidAmount = 25.50m
        });

        Assert.Equal(centerId, dto.CenterId);
        Assert.Equal(25.50m, dto.TotalPaidAmount);
        purchases.Verify(r => r.Add(It.Is<Purchase>(p => p.TotalPaidAmount == 25.50m && p.CenterId == centerId)), Times.Once);
        uow.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }
}
