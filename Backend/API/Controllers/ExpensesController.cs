using API.Attributes;
using API.Infrastructure;
using Application.Common.Permissions;
using Application.Dtos.Expenses;
using Application.Interfaces.Services;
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

    public ExpensesController(IExpenseService expenses)
    {
        _expenses = expenses;
    }

    [HttpPost]
    [AuthorizePermission(SystemPermissions.Expenses.Create)]
    public async Task<IResult> Create([FromBody] CreateExpenseRequest request, CancellationToken cancellationToken)
    {
        var data = await _expenses.CreateAsync(request, cancellationToken);
        return ApiResponse.Success("تم إنشاء المصروف.", data, StatusCodes.Status201Created);
    }

    [HttpGet]
    [AuthorizePermission(SystemPermissions.Expenses.View)]
    public async Task<IResult> List(
        [FromQuery] DateTimeOffset? fromUtc,
        [FromQuery] DateTimeOffset? toUtc,
        [FromQuery] ExpenseCategory? category,
        CancellationToken cancellationToken)
    {
        var data = await _expenses.ListAsync(fromUtc, toUtc, category, cancellationToken);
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
