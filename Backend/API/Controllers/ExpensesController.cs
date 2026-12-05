using API.Attributes;
using API.Infrastructure;
using API.Live;
using Application.Common.Paging;
using Application.Common.Permissions;
using Application.Dtos.Expenses;
using Application.Interfaces.Services;
using Application.Services.Idempotency;
using Domain.Enums;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class ExpensesController : ControllerBase
{
    private readonly IExpenseService _expenses;
    private readonly IIdempotentCreate _idempotent;
    private readonly LiveRequestContext _live;

    public ExpensesController(IExpenseService expenses, IIdempotentCreate idempotent, LiveRequestContext live)
    {
        _expenses = expenses;
        _idempotent = idempotent;
        _live = live;
    }

    [HttpPost]
    [AuthorizePermission(SystemPermissions.Expenses.Create)]
    public async Task<IResult> Create([FromBody] CreateExpenseRequest request, CancellationToken cancellationToken)
    {
        var outcome = await _idempotent.ExecuteForCenterAsync(
            _live.IdempotencyKey,
            request,
            "expense",
            async () =>
            {
                var data = await _expenses.CreateAsync(request, cancellationToken);
                return (data.Id.ToString(), data);
            },
            cancellationToken);

        if (!outcome.IsReplay)
            await _live.PublishStoreAsync("expenses", cancellationToken);

        return ApiResponse.Success("تم إنشاء المصروف.", outcome.Value, StatusCodes.Status201Created);
    }

    [HttpGet]
    [AuthorizePermission(SystemPermissions.Expenses.View)]
    /// <summary>Returns one page of expenses for the current center.</summary>
    public async Task<IResult> List(
        [FromQuery] DateTimeOffset? fromUtc,
        [FromQuery] DateTimeOffset? toUtc,
        [FromQuery] ExpenseCategory? category,
        [FromQuery] int? page,
        [FromQuery] int? pageSize,
        CancellationToken cancellationToken)
    {
        var data = await _expenses.ListAsync(fromUtc, toUtc, category, PageRequest.Normalize(page, pageSize), cancellationToken);
        return ApiResponse.Success("تم جلب المصروفات.", data);
    }

    [HttpGet("{id:guid}")]
    [AuthorizePermission(SystemPermissions.Expenses.View)]
    public async Task<IResult> GetById(Guid id, CancellationToken cancellationToken)
    {
        var data = await _expenses.GetByIdAsync(id, cancellationToken);
        return ApiResponse.Success("تم جلب المصروف.", data);
    }
}
