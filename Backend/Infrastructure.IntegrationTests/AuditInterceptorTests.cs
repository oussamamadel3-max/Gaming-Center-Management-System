using Domain.Entities.Gaming;
using Domain.Enums;
using Microsoft.EntityFrameworkCore;

namespace Infrastructure.IntegrationTests;

/// <summary>
/// Regression coverage for `DEF-09`, found while running `TASK-011`'s live HTTP tests:
/// `AuditInterceptor.Apply` iterated `ChangeTracker.Entries()` while adding new `AuditLog` rows
/// to the same `ChangeTracker` inside the loop, which threw `InvalidOperationException`
/// ("Collection was modified") on every real `SaveChangesAsync` that touched any
/// `IAuditableEntity` — i.e. every create/update/delete in the live app. Fixed by materializing
/// the entries with `.ToList()` before iterating. Only a real `AppDbContext` + real PostgreSQL
/// reproduces this (mocked-repository unit tests never exercise the EF `ChangeTracker`).
/// </summary>
[Collection("Postgres container")]
public class AuditInterceptorTests
{
    private readonly PostgresContainerFixture _fixture;

    public AuditInterceptorTests(PostgresContainerFixture fixture)
    {
        _fixture = fixture;
    }

    [Fact]
    public async Task SaveChangesAsync_AddingOneAuditableEntity_DoesNotThrow_AndWritesAnAuditLogRow()
    {
        using var context = _fixture.CreateContextWithAuditing(new FakeCurrentUser());

        var center = new Center { Id = Guid.NewGuid(), CenterName = $"Audit Test {Guid.NewGuid():N}", IsActive = true };
        context.Centers.Add(center);

        await context.SaveChangesAsync();

        var auditRows = await context.AuditLogs
            .Where(a => a.EntityName == nameof(Center) && a.RecordGuid == center.Id)
            .ToListAsync();
        Assert.Single(auditRows);
        Assert.Equal("Added", auditRows[0].Action);
    }

    [Fact]
    public async Task SaveChangesAsync_AddingAndModifyingTwoAuditableEntitiesInOneCall_DoesNotThrow_AndWritesBothAuditLogRows()
    {
        var centerId = Guid.NewGuid();
        using (var seedContext = _fixture.CreateContext())
        {
            seedContext.Centers.Add(new Center { Id = centerId, CenterName = $"Audit Test {Guid.NewGuid():N}", IsActive = true });
            await seedContext.SaveChangesAsync();
        }

        Guid deviceId;
        using (var seedContext = _fixture.CreateContext())
        {
            var device = new Device
            {
                Id = Guid.NewGuid(),
                CenterId = centerId,
                Name = $"Device {Guid.NewGuid():N}",
                DeviceType = DeviceType.PlayStation,
                IndicativeHourlyRate = 5m,
                Status = DeviceStatus.Available
            };
            seedContext.Devices.Add(device);
            await seedContext.SaveChangesAsync();
            deviceId = device.Id;
        }

        // Mirrors GamingSessionService.StartAsync: one Modified entity (Device) plus one Added
        // entity (GamingSession) saved together — exactly the shape that reproduced `DEF-09`.
        using var context = _fixture.CreateContextWithAuditing(new FakeCurrentUser { CenterId = centerId });
        var trackedDevice = await context.Devices.SingleAsync(d => d.Id == deviceId);
        trackedDevice.Status = DeviceStatus.Busy;

        var session = new GamingSession
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            DeviceId = deviceId,
            StartTimeUtc = DateTimeOffset.UtcNow,
            Status = SessionStatus.Active
        };
        context.GamingSessions.Add(session);

        await context.SaveChangesAsync();

        var auditRows = await context.AuditLogs
            .Where(a => a.CenterId == centerId)
            .ToListAsync();
        Assert.Contains(auditRows, a => a.EntityName == nameof(Device) && a.Action == "Modified");
        Assert.Contains(auditRows, a => a.EntityName == nameof(GamingSession) && a.Action == "Added");
    }
}
