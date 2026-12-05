using API.Attributes;
using API.Infrastructure;
using API.Live;
using Application.Common.Paging;
using Application.Common.Permissions;
using Application.Dtos.Sales;
using Application.Interfaces.Services;
using Application.Services.Idempotency;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class SalesController : ControllerBase
{
    private readonly ISaleService _sales;
    private readonly IIdempotentCreate _idempotent;
    private readonly LiveRequestContext _live;

    public SalesController(ISaleService sales, IIdempotentCreate idempotent, LiveRequestContext live)
    {
        _sales = sales;
        _idempotent = idempotent;
        _live = live;
    }

    [HttpPost]
    [AuthorizePermission(SystemPermissions.Sales.Create)]
    public async Task<IResult> Create([FromBody] CreateSaleRequest request, CancellationToken cancellationToken)
    {
        var outcome = await _idempotent.ExecuteForCenterAsync(
            _live.IdempotencyKey,
            request,
            "sale",
            async () =>
            {
                var data = await _sales.CreateAsync(request, cancellationToken);
                return (data.Id.ToString(), data);
            },
            cancellationToken);

        if (!outcome.IsReplay)
            await _live.PublishStoreAsync("sales", cancellationToken);

        return ApiResponse.Success("تم إنشاء البيع.", outcome.Value, StatusCodes.Status201Created);
    }

    [HttpGet]
    [AuthorizePermission(SystemPermissions.Sales.View)]
    /// <summary>Returns one page of sales for the current center.</summary>
    public async Task<IResult> List(
        [FromQuery] DateTimeOffset? fromUtc,
        [FromQuery] DateTimeOffset? toUtc,
        [FromQuery] int? page,
        [FromQuery] int? pageSize,
        CancellationToken cancellationToken)
    {
        var data = await _sales.ListAsync(fromUtc, toUtc, PageRequest.Normalize(page, pageSize), cancellationToken);
        return ApiResponse.Success("تم جلب المبيعات.", data);
    }

    [HttpGet("{id:guid}")]
    [AuthorizePermission(SystemPermissions.Sales.View)]
    public async Task<IResult> GetById(Guid id, CancellationToken cancellationToken)
    {
        var data = await _sales.GetByIdAsync(id, cancellationToken);
        return ApiResponse.Success("تم جلب البيع.", data);
    }

    [HttpGet("suggest")]
    [AuthorizePermission(SystemPermissions.Sales.View)]
    public async Task<IResult> Suggest([FromQuery] string prefix = "", CancellationToken cancellationToken = default)
    {
        var data = await _sales.SuggestItemsAsync(prefix, cancellationToken);
        return ApiResponse.Success("اقتراحات الأصناف.", data);
    }
}
