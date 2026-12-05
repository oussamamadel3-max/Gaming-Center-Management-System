using API.Attributes;
using API.Infrastructure;
using API.Live;
using Application.Common.Paging;
using Application.Common.Permissions;
using Application.Dtos.Sessions;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class SessionsController : ControllerBase
{
    private readonly IGamingSessionService _sessions;
    private readonly LiveRequestContext _live;

    public SessionsController(IGamingSessionService sessions, LiveRequestContext live)
    {
        _sessions = sessions;
        _live = live;
    }

    /// <summary>
    /// Lists gaming sessions for the authenticated center with optional filters.
    /// </summary>
    [HttpGet]
    [AuthorizePermission(SystemPermissions.Sessions.View)]
    public async Task<IResult> List(
        [FromQuery] SessionFilter? filter,
        [FromQuery] int? page,
        [FromQuery] int? pageSize,
        CancellationToken cancellationToken)
    {
        var data = await _sessions.ListAsync(filter, PageRequest.Normalize(page, pageSize), cancellationToken);
        return ApiResponse.Success("تم جلب سجل الجلسات.", data);
    }

    [HttpPost("start/{deviceId:guid}")]
    [AuthorizePermission(SystemPermissions.Sessions.Start)]
    public async Task<IResult> Start(Guid deviceId, CancellationToken cancellationToken)
    {
        var data = await _sessions.StartAsync(deviceId, cancellationToken);
        await _live.PublishStoreAsync("sessions", cancellationToken);
        return ApiResponse.Success("تم بدء الجلسة.", data, StatusCodes.Status201Created);
    }

    [HttpPost("{sessionId:guid}/end")]
    [AuthorizePermission(SystemPermissions.Sessions.End)]
    public async Task<IResult> End(Guid sessionId, [FromBody] EndSessionRequest request, CancellationToken cancellationToken)
    {
        var data = await _sessions.EndAsync(sessionId, request, cancellationToken);
        await _live.PublishStoreAsync("sessions", cancellationToken);
        return ApiResponse.Success("تم إنهاء الجلسة.", data);
    }

    [HttpGet("active")]
    [AuthorizePermission(SystemPermissions.Sessions.View)]
    public async Task<IResult> Active(CancellationToken cancellationToken)
    {
        var data = await _sessions.GetActiveSessionsAsync(cancellationToken);
        return ApiResponse.Success("تم جلب الجلسات النشطة.", data);
    }

    [HttpGet("{sessionId:guid}")]
    [AuthorizePermission(SystemPermissions.Sessions.View)]
    public async Task<IResult> GetById(Guid sessionId, CancellationToken cancellationToken)
    {
        var data = await _sessions.GetByIdAsync(sessionId, cancellationToken);
        return ApiResponse.Success("تم جلب الجلسة.", data);
    }
}
