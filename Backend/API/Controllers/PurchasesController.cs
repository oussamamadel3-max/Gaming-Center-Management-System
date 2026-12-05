using API.Attributes;
using API.Infrastructure;
using API.Live;
using Application.Common.Permissions;
using Application.Dtos.Purchases;
using Application.Interfaces.Services;
using Application.Services.Idempotency;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class PurchasesController : ControllerBase
{
    private readonly IPurchaseService _purchases;
    private readonly IIdempotentCreate _idempotent;
    private readonly LiveRequestContext _live;

    public PurchasesController(IPurchaseService purchases, IIdempotentCreate idempotent, LiveRequestContext live)
    {
        _purchases = purchases;
        _idempotent = idempotent;
        _live = live;
    }

    [HttpPost]
    [AuthorizePermission(SystemPermissions.Purchases.Create)]
    public async Task<IResult> Create([FromBody] CreatePurchaseRequest request, CancellationToken cancellationToken)
    {
        var outcome = await _idempotent.ExecuteForCenterAsync(
            _live.IdempotencyKey,
            request,
            "purchase",
            async () =>
            {
                var data = await _purchases.CreateAsync(request, cancellationToken);
                return (data.Id.ToString(), data);
            },
            cancellationToken);

        if (!outcome.IsReplay)
            await _live.PublishStoreAsync("purchases", cancellationToken);

        return ApiResponse.Success("تم إنشاء المشترى.", outcome.Value, StatusCodes.Status201Created);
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
