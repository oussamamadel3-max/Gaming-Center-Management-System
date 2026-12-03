using API.Attributes;
using API.Infrastructure;
using Application.Common.Permissions;
using Application.Dtos.Devices;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class DevicesController : ControllerBase
{
    private readonly IDeviceService _devices;

    public DevicesController(IDeviceService devices)
    {
        _devices = devices;
    }

    [HttpGet]
    [AuthorizePermission(SystemPermissions.Devices.View)]
    public async Task<IResult> List([FromQuery] DeviceFilter? filter, CancellationToken cancellationToken)
    {
        var data = await _devices.ListAsync(filter, cancellationToken);
        return ApiResponse.Success("تم جلب الأجهزة.", data);
    }

    [HttpGet("{id:guid}")]
    [AuthorizePermission(SystemPermissions.Devices.View)]
    public async Task<IResult> GetById(Guid id, CancellationToken cancellationToken)
    {
        var data = await _devices.GetByIdAsync(id, cancellationToken);
        return ApiResponse.Success("تم جلب الجهاز.", data);
    }

    [HttpPost]
    [AuthorizePermission(SystemPermissions.Devices.Create)]
    public async Task<IResult> Create([FromBody] CreateDeviceRequest request, CancellationToken cancellationToken)
    {
        var data = await _devices.CreateAsync(request, cancellationToken);
        return ApiResponse.Success("تم إنشاء الجهاز.", data, StatusCodes.Status201Created);
    }

    [HttpPut("{id:guid}")]
    [AuthorizePermission(SystemPermissions.Devices.Update)]
    public async Task<IResult> Update(Guid id, [FromBody] UpdateDeviceRequest request, CancellationToken cancellationToken)
    {
        var data = await _devices.UpdateAsync(id, request, cancellationToken);
        return ApiResponse.Success("تم تحديث الجهاز.", data);
    }

    [HttpPatch("{id:guid}/status")]
    [AuthorizePermission(SystemPermissions.Devices.ChangeStatus)]
    public async Task<IResult> ChangeStatus(Guid id, [FromBody] ChangeDeviceStatusRequest request, CancellationToken cancellationToken)
    {
        var data = await _devices.ChangeStatusAsync(id, request, cancellationToken);
        return ApiResponse.Success("تم تغيير حالة الجهاز.", data);
    }
}
