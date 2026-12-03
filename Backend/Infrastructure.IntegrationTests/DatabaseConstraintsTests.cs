using Domain.Entities.Gaming;
using Domain.Enums;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace Infrastructure.IntegrationTests;

/// <summary>
/// `TASK-012`: real PostgreSQL-backed tests (Testcontainers) proving the DB-level invariants
/// `ARCHITECTURE_RULES.md` §3 requires are not only application-level checks, plus that every
/// migration (including `InitialCreate`) applies cleanly end-to-end against a throwaway container.
/// </summary>
[Collection("Postgres container")]
public class DatabaseConstraintsTests
{
    private readonly PostgresContainerFixture _fixture;

    public DatabaseConstraintsTests(PostgresContainerFixture fixture)
    {
        _fixture = fixture;
    }

    [Fact]
    public async Task Migrations_AllApplyEndToEnd_AgainstFreshContainer()
    {
        using var context = _fixture.CreateContext();

        var applied = await context.Database.GetAppliedMigrationsAsync();
        var pending = await context.Database.GetPendingMigrationsAsync();

        Assert.Equal(context.Database.GetMigrations().Count(), applied.Count());
        Assert.Empty(pending);
    }

    [Fact]
    public async Task GamingSessions_UniqueActiveIndexOnDevice_RejectsConcurrentDoubleStart()
    {
        var (centerId, deviceId) = await SeedCenterAndDeviceAsync();

        using var first = _fixture.CreateContext();
        first.GamingSessions.Add(new GamingSession
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            DeviceId = deviceId,
            StartTimeUtc = DateTimeOffset.UtcNow,
            Status = SessionStatus.Active
        });
        await first.SaveChangesAsync();

        using var second = _fixture.CreateContext();
        second.GamingSessions.Add(new GamingSession
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            DeviceId = deviceId,
            StartTimeUtc = DateTimeOffset.UtcNow,
            Status = SessionStatus.Active
        });

        var ex = await Assert.ThrowsAsync<DbUpdateException>(() => second.SaveChangesAsync());
        Assert.IsType<PostgresException>(ex.InnerException);
        Assert.Equal("23505", ((PostgresException)ex.InnerException!).SqlState);
    }

    [Fact]
    public async Task GamingSessions_UniqueActiveIndex_AllowsASecondCompletedSessionOnSameDevice()
    {
        var (centerId, deviceId) = await SeedCenterAndDeviceAsync();

        using var first = _fixture.CreateContext();
        first.GamingSessions.Add(new GamingSession
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            DeviceId = deviceId,
            StartTimeUtc = DateTimeOffset.UtcNow.AddHours(-2),
            EndTimeUtc = DateTimeOffset.UtcNow.AddHours(-1),
            Status = SessionStatus.Completed
        });
        await first.SaveChangesAsync();

        using var second = _fixture.CreateContext();
        second.GamingSessions.Add(new GamingSession
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            DeviceId = deviceId,
            StartTimeUtc = DateTimeOffset.UtcNow,
            Status = SessionStatus.Active
        });

        await second.SaveChangesAsync();
        Assert.True(true);
    }

    [Fact]
    public async Task Devices_UniqueIndexOnCenterIdAndName_RejectsDuplicateNameInSameCenter()
    {
        var centerId = await SeedCenterAsync();

        using var first = _fixture.CreateContext();
        first.Devices.Add(new Device
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            Name = "PS5-1",
            DeviceType = DeviceType.PlayStation,
            IndicativeHourlyRate = 5m,
            Status = DeviceStatus.Available
        });
        await first.SaveChangesAsync();

        using var second = _fixture.CreateContext();
        second.Devices.Add(new Device
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            Name = "PS5-1",
            DeviceType = DeviceType.PC,
            IndicativeHourlyRate = 3m,
            Status = DeviceStatus.Available
        });

        var ex = await Assert.ThrowsAsync<DbUpdateException>(() => second.SaveChangesAsync());
        Assert.IsType<PostgresException>(ex.InnerException);
        Assert.Equal("23505", ((PostgresException)ex.InnerException!).SqlState);
    }

    [Fact]
    public async Task Devices_UniqueIndexOnCenterIdAndName_AllowsSameNameInDifferentCenters()
    {
        var centerA = await SeedCenterAsync();
        var centerB = await SeedCenterAsync();

        using var first = _fixture.CreateContext();
        first.Devices.Add(new Device
        {
            Id = Guid.NewGuid(),
            CenterId = centerA,
            Name = "PS5-1",
            DeviceType = DeviceType.PlayStation,
            IndicativeHourlyRate = 5m,
            Status = DeviceStatus.Available
        });
        await first.SaveChangesAsync();

        using var second = _fixture.CreateContext();
        second.Devices.Add(new Device
        {
            Id = Guid.NewGuid(),
            CenterId = centerB,
            Name = "PS5-1",
            DeviceType = DeviceType.PlayStation,
            IndicativeHourlyRate = 5m,
            Status = DeviceStatus.Available
        });

        await second.SaveChangesAsync();
        Assert.True(true);
    }

    [Fact]
    public async Task Sales_UniqueIndexOnCenterIdAndSaleNumber_RejectsDuplicateSaleNumberInSameCenter()
    {
        var centerId = await SeedCenterAsync();

        using var first = _fixture.CreateContext();
        first.Sales.Add(new Sale
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            SaleNumber = 1,
            SaleDateTimeUtc = DateTimeOffset.UtcNow,
            TotalAmount = 10m
        });
        await first.SaveChangesAsync();

        using var second = _fixture.CreateContext();
        second.Sales.Add(new Sale
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            SaleNumber = 1,
            SaleDateTimeUtc = DateTimeOffset.UtcNow,
            TotalAmount = 20m
        });

        var ex = await Assert.ThrowsAsync<DbUpdateException>(() => second.SaveChangesAsync());
        Assert.IsType<PostgresException>(ex.InnerException);
        Assert.Equal("23505", ((PostgresException)ex.InnerException!).SqlState);
    }

    private async Task<Guid> SeedCenterAsync()
    {
        using var context = _fixture.CreateContext();
        var center = new Center
        {
            Id = Guid.NewGuid(),
            CenterName = $"Test Center {Guid.NewGuid():N}",
            IsActive = true,
            CreatedAtUtc = DateTimeOffset.UtcNow
        };
        context.Centers.Add(center);
        await context.SaveChangesAsync();
        return center.Id;
    }

    private async Task<(Guid CenterId, Guid DeviceId)> SeedCenterAndDeviceAsync()
    {
        var centerId = await SeedCenterAsync();

        using var context = _fixture.CreateContext();
        var device = new Device
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            Name = $"Device {Guid.NewGuid():N}",
            DeviceType = DeviceType.PlayStation,
            IndicativeHourlyRate = 5m,
            Status = DeviceStatus.Available
        };
        context.Devices.Add(device);
        await context.SaveChangesAsync();
        return (centerId, device.Id);
    }
}
