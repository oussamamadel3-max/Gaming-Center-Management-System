using Application.Interfaces.Repositories;
using Domain.Entities.Gaming;
using Moq;

namespace Application.Tests.Services;

/// <summary>
/// Gives operational-service unit tests an open subscription so they still exercise their own rules.
/// </summary>
internal static class TestSubscriptions
{
    public static void Allow(Mock<IUnitOfWork> unitOfWork)
    {
        var centers = new Mock<ICenterRepository>();
        centers.Setup(c => c.GetByIdAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(new Center
            {
                IsActive = true,
                SubscriptionStartUtc = DateTimeOffset.UtcNow.AddDays(-2),
                SubscriptionEndUtc = DateTimeOffset.UtcNow.AddYears(1)
            });
        unitOfWork.SetupGet(u => u.Centers).Returns(centers.Object);
    }
}
