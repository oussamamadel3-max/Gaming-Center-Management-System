using API.Attributes;
using API.Infrastructure;
using Application.Common.Permissions;
using Application.Dtos.Purchases;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class PurchasesController : ControllerBase
{
    private readonly IPurchaseService _purchases;

    public PurchasesController(IPurchaseService purchases)
    {
        _purchases = purchases;
    }

    [HttpPost]
    [AuthorizePermission(SystemPermissions.Purchases.Create)]
    public async Task<IResult> Create([FromBody] CreatePurchaseRequest request, CancellationToken cancellationToken)
    {
        var data = await _purchases.CreateAsync(request, cancellationToken);
        return ApiResponse.Success("تم إنشاء المشترى.", data, StatusCodes.Status201Created);
    }

    [HttpGet]
    [AuthorizePermission(SystemPermissions.Purchases.View)]
    public async Task<IResult> List(
        [FromQuery] DateTimeOffset? fromUtc,
        [FromQuery] DateTimeOffset? toUtc,
        CancellationToken cancellationToken)
    {
        var data = await _purchases.ListAsync(fromUtc, toUtc, cancellationToken);
        return ApiResponse.Success("تم جلب المشتريات.", data);
    }

    [HttpGet("{id:guid}")]
    [AuthorizePermission(SystemPermissions.Purchases.View)]
    public async Task<IResult> GetById(Guid id, CancellationToken cancellationToken)
    {
        var data = await _purchases.GetByIdAsync(id, cancellationToken);
        return ApiResponse.Success("تم جلب المشترى.", data);
    }
}
