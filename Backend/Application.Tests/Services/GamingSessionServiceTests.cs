using Application.Common.Security;
using Application.Dtos.Sessions;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Services.Sessions;
using Domain.Entities.Gaming;
using Domain.Enums;
using Moq;

namespace Application.Tests.Services;

public class GamingSessionServiceTests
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
    public async Task StartAsync_AvailableDevice_StartsSessionAndSetsDeviceBusy()
    {
        var centerId = Guid.NewGuid();
        var deviceId = Guid.NewGuid();
        var device = new Device
        {
            Id = deviceId,
            CenterId = centerId,
            Name = "PS5-1",
            DeviceType = DeviceType.PlayStation,
            Status = DeviceStatus.Available,
            IndicativeHourlyRate = 5m
        };

        var devices = new Mock<IDeviceRepository>();
        devices.Setup(r => r.GetByIdForCenterAsync(deviceId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(device);

        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetActiveSessionForDeviceAsync(deviceId, It.IsAny<CancellationToken>()))
            .ReturnsAsync((GamingSession?)null);

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.Devices).Returns(devices.Object);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);

        var svc = new GamingSessionService(uow.Object, CreateGate(centerId));
        var result = await svc.StartAsync(deviceId);

        Assert.Equal(deviceId, result.DeviceId);
        Assert.Equal("PS5-1", result.DeviceName);
        Assert.Equal(DeviceStatus.Busy, device.Status);
        sessions.Verify(r => r.Add(It.Is<GamingSession>(s => s.Status == SessionStatus.Active && s.DeviceId == deviceId)), Times.Once);
        uow.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }

    [Theory]
    [InlineData(DeviceStatus.Busy)]
    [InlineData(DeviceStatus.Maintenance)]
    [InlineData(DeviceStatus.Disabled)]
    public async Task StartAsync_DeviceNotAvailable_ThrowsConflictException(DeviceStatus status)
    {
        var centerId = Guid.NewGuid();
        var deviceId = Guid.NewGuid();
        var devices = new Mock<IDeviceRepository>();
        devices.Setup(r => r.GetByIdForCenterAsync(deviceId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new Device { Id = deviceId, CenterId = centerId, Status = status });

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.Devices).Returns(devices.Object);

        var svc = new GamingSessionService(uow.Object, CreateGate(centerId));
        await Assert.ThrowsAsync<ConflictException>(() => svc.StartAsync(deviceId));
    }

    [Fact]
    public async Task StartAsync_ActiveSessionAlreadyExists_ThrowsConflictException()
    {
        var centerId = Guid.NewGuid();
        var deviceId = Guid.NewGuid();

        var devices = new Mock<IDeviceRepository>();
        devices.Setup(r => r.GetByIdForCenterAsync(deviceId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new Device { Id = deviceId, CenterId = centerId, Status = DeviceStatus.Available });

        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetActiveSessionForDeviceAsync(deviceId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new GamingSession { Id = Guid.NewGuid(), DeviceId = deviceId, Status = SessionStatus.Active });

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.Devices).Returns(devices.Object);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);

        var svc = new GamingSessionService(uow.Object, CreateGate(centerId));
        await Assert.ThrowsAsync<ConflictException>(() => svc.StartAsync(deviceId));
    }

    [Fact]
    public async Task EndAsync_ActiveSession_CompletesSessionAndFreesDevice()
    {
        var centerId = Guid.NewGuid();
        var deviceId = Guid.NewGuid();
        var sessionId = Guid.NewGuid();
        var session = new GamingSession
        {
            Id = sessionId,
            CenterId = centerId,
            DeviceId = deviceId,
            StartTimeUtc = DateTimeOffset.UtcNow.AddHours(-1),
            Status = SessionStatus.Active
        };
        var device = new Device
        {
            Id = deviceId,
            CenterId = centerId,
            Name = "PC-1",
            DeviceType = DeviceType.PC,
            Status = DeviceStatus.Busy
        };

        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetByIdForCenterAsync(sessionId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(session);

        var devices = new Mock<IDeviceRepository>();
        devices.Setup(r => r.GetByIdForCenterAsync(deviceId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(device);

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);
        uow.SetupGet(u => u.Devices).Returns(devices.Object);

        var svc = new GamingSessionService(uow.Object, CreateGate(centerId));
        var dto = await svc.EndAsync(sessionId, new EndSessionRequest { ManualPlayCost = 6.50m });

        Assert.Equal(SessionStatus.Completed, session.Status);
        Assert.Equal(6.50m, session.ManualPlayCost);
        Assert.NotNull(session.EndTimeUtc);
        Assert.Equal(DeviceStatus.Available, device.Status);
        Assert.Equal(6.50m, dto.ManualPlayCost);
        uow.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }

    /// <summary>
    /// <c>DEF-10</c> guard: when the repository returns a session whose <c>Device</c> navigation
    /// is already populated (mirroring <c>.Include(s =&gt; s.Device)</c>), <c>EndAsync</c> must
    /// clear that navigation before <c>Update(session)</c> so EF Core does not try to attach a
    /// second <c>Device</c> instance with the same key alongside the independently-loaded device.
    /// </summary>
    [Fact]
    public async Task EndAsync_WhenSessionIncludesDeviceNavigation_ClearsDeviceBeforeUpdate_Def10()
    {
        var centerId = Guid.NewGuid();
        var deviceId = Guid.NewGuid();
        var sessionId = Guid.NewGuid();
        var includedDevice = new Device
        {
            Id = deviceId,
            CenterId = centerId,
            Name = "Included-Nav",
            DeviceType = DeviceType.PlayStation,
            Status = DeviceStatus.Busy
        };
        var session = new GamingSession
        {
            Id = sessionId,
            CenterId = centerId,
            DeviceId = deviceId,
            StartTimeUtc = DateTimeOffset.UtcNow.AddMinutes(-30),
            Status = SessionStatus.Active,
            Device = includedDevice
        };
        var trackedDevice = new Device
        {
            Id = deviceId,
            CenterId = centerId,
            Name = "Tracked",
            DeviceType = DeviceType.PlayStation,
            Status = DeviceStatus.Busy
        };

        GamingSession? updatedSession = null;
        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetByIdForCenterAsync(sessionId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(session);
        sessions.Setup(r => r.Update(It.IsAny<GamingSession>()))
            .Callback<GamingSession>(s => updatedSession = s);

        var devices = new Mock<IDeviceRepository>();
        devices.Setup(r => r.GetByIdForCenterAsync(deviceId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(trackedDevice);

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);
        uow.SetupGet(u => u.Devices).Returns(devices.Object);

        var svc = new GamingSessionService(uow.Object, CreateGate(centerId));
        await svc.EndAsync(sessionId, new EndSessionRequest { ManualPlayCost = 3m });

        Assert.NotNull(updatedSession);
        Assert.Null(updatedSession!.Device);
        Assert.Equal(DeviceStatus.Available, trackedDevice.Status);
        sessions.Verify(r => r.Update(It.IsAny<GamingSession>()), Times.Once);
        devices.Verify(r => r.Update(trackedDevice), Times.Once);
    }

    [Fact]
    public async Task EndAsync_NegativeCost_ThrowsBadRequestException()
    {
        var centerId = Guid.NewGuid();
        var sessionId = Guid.NewGuid();
        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetByIdForCenterAsync(sessionId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new GamingSession { Id = sessionId, CenterId = centerId, Status = SessionStatus.Active });

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);

        var svc = new GamingSessionService(uow.Object, CreateGate(centerId));
        await Assert.ThrowsAsync<BadRequestException>(() => svc.EndAsync(sessionId, new EndSessionRequest { ManualPlayCost = -1m }));
    }

    [Fact]
    public async Task EndAsync_NotActiveSession_ThrowsConflictException()
    {
        var centerId = Guid.NewGuid();
        var sessionId = Guid.NewGuid();
        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetByIdForCenterAsync(sessionId, centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new GamingSession { Id = sessionId, CenterId = centerId, Status = SessionStatus.Completed });

        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);

        var svc = new GamingSessionService(uow.Object, CreateGate(centerId));
        await Assert.ThrowsAsync<ConflictException>(() => svc.EndAsync(sessionId, new EndSessionRequest { ManualPlayCost = 5m }));
    }

    [Fact]
    public async Task GetActiveSessionsAsync_UsesIncludedDevice_WithoutPerSessionDeviceLookup()
    {
        var centerId = Guid.NewGuid();
        var deviceId = Guid.NewGuid();
        var sessions = new Mock<IGamingSessionRepository>();
        sessions.Setup(r => r.GetActiveSessionsByCenterAsync(centerId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new[]
            {
                new GamingSession
                {
                    Id = Guid.NewGuid(),
                    CenterId = centerId,
                    DeviceId = deviceId,
                    StartTimeUtc = DateTimeOffset.UtcNow.AddMinutes(-15),
                    Status = SessionStatus.Active,
                    Device = new Device { Id = deviceId, Name = "PS5-02", DeviceType = DeviceType.PlayStation, IndicativeHourlyRate = 4m }
                }
            });

        var devices = new Mock<IDeviceRepository>();
        var uow = new Mock<IUnitOfWork>();
        TestSubscriptions.Allow(uow);
        uow.SetupGet(u => u.GamingSessions).Returns(sessions.Object);
        uow.SetupGet(u => u.Devices).Returns(devices.Object);

        var svc = new GamingSessionService(uow.Object, CreateGate(centerId));
        var active = await svc.GetActiveSessionsAsync();

        Assert.Single(active);
        Assert.Equal("PS5-02", active[0].DeviceName);
        devices.Verify(r => r.GetByIdForCenterAsync(It.IsAny<Guid>(), It.IsAny<Guid>(), It.IsAny<CancellationToken>()), Times.Never);
    }
}
