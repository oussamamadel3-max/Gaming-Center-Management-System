using API.Attributes;
using API.Infrastructure;
using Application.Common.Permissions;
using Application.Dtos.Dashboard;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class DashboardController : ControllerBase
{
    private readonly IDashboardService _dashboard;

    public DashboardController(IDashboardService dashboard)
    {
        _dashboard = dashboard;
    }

    [HttpGet]
    [AuthorizePermission(SystemPermissions.Dashboard.View)]
    public async Task<IResult> Get([FromQuery] DashboardRequest request, CancellationToken cancellationToken)
    {
        var data = await _dashboard.GetDashboardAsync(request, cancellationToken);
        return ApiResponse.Success("لوحة التحكم.", data);
    }
}
