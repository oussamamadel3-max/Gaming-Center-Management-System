using API.Attributes;
using API.Infrastructure;
using Application.Common.Permissions;
using Application.Dtos.Sales;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class SalesController : ControllerBase
{
    private readonly ISaleService _sales;

    public SalesController(ISaleService sales)
    {
        _sales = sales;
    }

    [HttpPost]
    [AuthorizePermission(SystemPermissions.Sales.Create)]
    public async Task<IResult> Create([FromBody] CreateSaleRequest request, CancellationToken cancellationToken)
    {
        var data = await _sales.CreateAsync(request, cancellationToken);
        return ApiResponse.Success("تم إنشاء البيع.", data, StatusCodes.Status201Created);
    }

    [HttpGet]
    [AuthorizePermission(SystemPermissions.Sales.View)]
    public async Task<IResult> List(
        [FromQuery] DateTimeOffset? fromUtc,
        [FromQuery] DateTimeOffset? toUtc,
        CancellationToken cancellationToken)
    {
        var data = await _sales.ListAsync(fromUtc, toUtc, cancellationToken);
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
