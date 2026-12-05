using Application.Common.Paging;
using Application.Common.Security;
using Application.Dtos.Sessions;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Entities.Gaming;
using Domain.Enums;

namespace Application.Services.Sessions;

public class GamingSessionService : IGamingSessionService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly CenterScopeGate _centerScopeGate;

    public GamingSessionService(IUnitOfWork unitOfWork, CenterScopeGate centerScopeGate)
    {
        _unitOfWork = unitOfWork;
        _centerScopeGate = centerScopeGate;
    }

    public async Task<StartSessionResponse> StartAsync(Guid deviceId, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var device = await _unitOfWork.Devices.GetByIdForCenterAsync(deviceId, centerId, cancellationToken)
            ?? throw new NotFoundException("الجهاز", deviceId);

        if (device.Status != DeviceStatus.Available)
            throw new ConflictException("لا يمكن بدء جلسة إلا على جهاز متاح.");

        var existing = await _unitOfWork.GamingSessions.GetActiveSessionForDeviceAsync(device.Id, cancellationToken);
        if (existing is not null)
            throw new ConflictException("يوجد بالفعل جلسة نشطة على هذا الجهاز.");

        var now = DateTimeOffset.UtcNow;
        var session = new GamingSession
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            DeviceId = device.Id,
            StartTimeUtc = now,
            Status = SessionStatus.Active,
            CreatedAt = now
        };

        device.Status = DeviceStatus.Busy;
        device.UpdatedAt = now;

        _unitOfWork.GamingSessions.Add(session);
        _unitOfWork.Devices.Update(device);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return new StartSessionResponse
        {
            SessionId = session.Id,
            DeviceId = device.Id,
            DeviceName = device.Name,
            StartTimeUtc = session.StartTimeUtc,
            ServerUtcNow = now,
            IndicativeHourlyRate = device.IndicativeHourlyRate
        };
    }

    public async Task<GamingSessionDto> EndAsync(Guid sessionId, EndSessionRequest request, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var session = await _unitOfWork.GamingSessions.GetByIdForCenterAsync(sessionId, centerId, cancellationToken)
            ?? throw new NotFoundException("جلسة اللعب", sessionId);

        if (session.Status != SessionStatus.Active)
            throw new ConflictException("الجلسة ليست نشطة.");

        if (request.ManualPlayCost < 0)
            throw new BadRequestException("تكلفة اللعب اليدوية يجب ألا تكون سالبة.");

        var device = await _unitOfWork.Devices.GetByIdForCenterAsync(session.DeviceId, centerId, cancellationToken)
            ?? throw new NotFoundException("الجهاز", session.DeviceId);

        var now = DateTimeOffset.UtcNow;
        session.EndTimeUtc = now;
        session.ManualPlayCost = request.ManualPlayCost;
        session.Status = SessionStatus.Completed;
        session.UpdatedAt = now;

        device.Status = DeviceStatus.Available;
        device.UpdatedAt = now;

        session.Device = null;

        _unitOfWork.GamingSessions.Update(session);
        _unitOfWork.Devices.Update(device);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return MapSession(session, device);
    }

    public async Task<GamingSessionDto> GetByIdAsync(Guid sessionId, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var session = await _unitOfWork.GamingSessions.GetByIdForCenterAsync(sessionId, centerId, cancellationToken)
            ?? throw new NotFoundException("جلسة اللعب", sessionId);

        var device = await _unitOfWork.Devices.GetByIdForCenterAsync(session.DeviceId, centerId, cancellationToken);
        return MapSession(session, device);
    }

    /// <summary>
    /// Returns all active gaming sessions for the current center along with server UTC time for elapsed-time calculation.
    /// </summary>
    public async Task<IReadOnlyList<ActiveSessionDto>> GetActiveSessionsAsync(CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var sessions = await _unitOfWork.GamingSessions.GetActiveSessionsByCenterAsync(centerId, cancellationToken);
        var now = DateTimeOffset.UtcNow;

        Dictionary<Guid, Device>? fallbackDevices = null;
        if (sessions.Any(s => s.Device is null))
        {
            var devices = await _unitOfWork.Devices.GetDevicesByCenterAsync(centerId, null, cancellationToken);
            fallbackDevices = devices.ToDictionary(d => d.Id);
        }

        return sessions.Select(session =>
        {
            var device = session.Device ?? fallbackDevices?.GetValueOrDefault(session.DeviceId);
            return new ActiveSessionDto
            {
                SessionId = session.Id,
                DeviceId = session.DeviceId,
                DeviceName = device?.Name ?? string.Empty,
                DeviceType = device?.DeviceType ?? default,
                StartTimeUtc = session.StartTimeUtc,
                ServerUtcNow = now,
                IndicativeHourlyRate = device?.IndicativeHourlyRate ?? 0
            };
        }).ToList();
    }

    /// <summary>
    /// Lists gaming sessions for the current center matching optional device, type, status, and date-range filters.
    /// </summary>
    /// <inheritdoc />
    public async Task<PagedResult<GamingSessionDto>> ListAsync(
        SessionFilter? filter,
        PageRequest page,
        CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        if (filter?.FromUtc is not null && filter.ToUtc is not null && filter.ToUtc < filter.FromUtc)
            throw new BadRequestException("تاريخ النهاية يجب أن يكون بعد أو يساوي تاريخ البداية.");

        var (sessions, total) = await _unitOfWork.GamingSessions.ListPageByCenterAsync(
            centerId,
            filter?.DeviceId,
            filter?.DeviceType,
            filter?.Status,
            filter?.FromUtc,
            filter?.ToUtc,
            page.Skip,
            page.PageSize,
            cancellationToken);

        return PagedResult<GamingSessionDto>.Create(sessions.Select(s => MapSession(s, s.Device)).ToList(), total, page);
    }

    private static GamingSessionDto MapSession(GamingSession session, Device? device) => new()
    {
        Id = session.Id,
        CenterId = session.CenterId,
        DeviceId = session.DeviceId,
        DeviceName = device?.Name ?? string.Empty,
        DeviceType = device?.DeviceType ?? default,
        StartTimeUtc = session.StartTimeUtc,
        EndTimeUtc = session.EndTimeUtc,
        ManualPlayCost = session.ManualPlayCost,
        Status = session.Status
    };
}
