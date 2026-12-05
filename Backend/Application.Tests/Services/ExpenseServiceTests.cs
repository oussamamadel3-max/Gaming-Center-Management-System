using Application.Common.Security;
using Application.Dtos.Expenses;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Services.Expenses;
using Domain.Entities.Gaming;
using Domain.Enums;
using Moq;

namespace Application.Tests.Services;

public class ExpenseServiceTests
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
    [InlineData(-10)]
    public async Task CreateAsync_NonPositiveAmount_ThrowsBadRequestException(decimal amount)
    {
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        var svc = new ExpenseService(uow.Object, CreateGate(Guid.NewGuid()));

        await Assert.ThrowsAsync<BadRequestException>(() => svc.CreateAsync(new CreateExpenseRequest
        {
            Category = ExpenseCategory.Electricity,
            Amount = amount
        }));
    }

    [Fact]
    public async Task CreateAsync_ValidExpense_SavesAndReturnsDto()
    {
        var centerId = Guid.NewGuid();
        var expenses = new Mock<IExpenseRepository>();
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.Expenses).Returns(expenses.Object);

        var svc = new ExpenseService(uow.Object, CreateGate(centerId));
        var dto = await svc.CreateAsync(new CreateExpenseRequest
        {
            Category = ExpenseCategory.Internet,
            Amount = 45.00m,
            Description = "Monthly fiber"
        });

        Assert.Equal(centerId, dto.CenterId);
        Assert.Equal(45.00m, dto.Amount);
        Assert.Equal(ExpenseCategory.Internet, dto.Category);
        expenses.Verify(r => r.Add(It.Is<OperationalExpense>(e => e.Amount == 45.00m && e.CenterId == centerId)), Times.Once);
        uow.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }
}
