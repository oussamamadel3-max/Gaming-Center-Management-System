using API.Attributes;
using API.Infrastructure;
using Application.Common.Permissions;
using Application.Dtos.Reports;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

[Authorize]
[Route("api/[controller]")]
[ApiController]
public class ReportsController : ControllerBase
{
    private readonly IReportService _reports;

    public ReportsController(IReportService reports)
    {
        _reports = reports;
    }

    [HttpGet("sessions")]
    [AuthorizePermission(SystemPermissions.Reports.View)]
    public async Task<IResult> Sessions([FromQuery] DateRangeRequest request, CancellationToken cancellationToken)
    {
        var data = await _reports.GetSessionReportAsync(request, cancellationToken);
        return ApiResponse.Success("تقرير الجلسات.", data);
    }

    [HttpGet("sales")]
    [AuthorizePermission(SystemPermissions.Reports.View)]
    public async Task<IResult> Sales([FromQuery] DateRangeRequest request, CancellationToken cancellationToken)
    {
        var data = await _reports.GetSalesReportAsync(request, cancellationToken);
        return ApiResponse.Success("تقرير المبيعات.", data);
    }

    [HttpGet("outgoings")]
    [AuthorizePermission(SystemPermissions.Reports.View)]
    public async Task<IResult> Outgoings([FromQuery] DateRangeRequest request, CancellationToken cancellationToken)
    {
        var data = await _reports.GetOutgoingsReportAsync(request, cancellationToken);
        return ApiResponse.Success("تقرير المصروفات والمشتريات.", data);
    }

    [HttpGet("profit")]
    [AuthorizePermission(SystemPermissions.Reports.View)]
    public async Task<IResult> Profit([FromQuery] DateRangeRequest request, CancellationToken cancellationToken)
    {
        var data = await _reports.GetProfitReportAsync(request, cancellationToken);
        return ApiResponse.Success("تقرير الأرباح.", data);
    }

    [HttpGet("ledger")]
    [AuthorizePermission(SystemPermissions.Reports.View)]
    public async Task<IResult> Ledger([FromQuery] LedgerRequest request, CancellationToken cancellationToken)
    {
        var data = await _reports.GetLedgerAsync(request, cancellationToken);
        return ApiResponse.Success("سجل الحركات المالية للوارد والصادر.", data);
    }
}
