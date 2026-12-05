using Application.Common.Security;
using Application.Dtos.Sales;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Services.Sales;
using Domain.Entities.Gaming;
using Domain.Enums;
using Moq;

namespace Application.Tests.Services;

public class SubscriptionGateTests
{
    [Fact]
    public async Task OperationalCall_WhenSubscriptionMissing_ThrowsSubscriptionInactive_WithoutWriting()
    {
        var centerId = Guid.NewGuid();
        var user = new Mock<ICurrentUser>();
        user.SetupGet(u => u.IsAuthenticated).Returns(true);
        user.SetupGet(u => u.IsServiceProvider).Returns(false);
        user.SetupGet(u => u.CenterId).Returns(centerId);

        var centers = new Mock<ICenterRepository>();
        centers.Setup(c => c.GetByIdAsync(centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new Center { Id = centerId, IsActive = true });
        var sales = new Mock<ISaleRepository>();
        var uow = new Mock<IUnitOfWork>();
        uow.SetupGet(u => u.Centers).Returns(centers.Object);
        uow.SetupGet(u => u.Sales).Returns(sales.Object);

        var svc = new SaleService(uow.Object, new CenterScopeGate(user.Object));
        var request = new CreateSaleRequest
        {
            Items = new()
            {
                new SaleItemRequest
                {
                    ItemName = "Water",
                    Category = SaleItemCategory.ColdDrinks,
                    Quantity = 1,
                    UnitPrice = 1m
                }
            }
        };

        await Assert.ThrowsAsync<SubscriptionInactiveException>(() => svc.CreateAsync(request));
        sales.Verify(s => s.Add(It.IsAny<Domain.Entities.Gaming.Sale>()), Times.Never);
    }
}
