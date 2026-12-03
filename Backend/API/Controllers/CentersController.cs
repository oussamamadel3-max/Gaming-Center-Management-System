using API.Attributes;
using API.Infrastructure;
using Application.Common.Permissions;
using Application.Dtos.Centers;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class CentersController : ControllerBase
{
    private readonly ICenterProvisioningService _centers;

    public CentersController(ICenterProvisioningService centers)
    {
        _centers = centers;
    }

    [HttpPost("provision")]
    [AuthorizePermission(SystemPermissions.ServiceProvider.ManageCenters)]
    public async Task<IResult> Provision([FromBody] ProvisionCenterRequest request, CancellationToken cancellationToken)
    {
        var data = await _centers.ProvisionCenterAsync(request, cancellationToken);
        return ApiResponse.Success("تم إنشاء المركز.", data, StatusCodes.Status201Created);
    }
}
