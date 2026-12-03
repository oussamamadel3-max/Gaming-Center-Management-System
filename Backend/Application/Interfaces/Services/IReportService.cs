using Application.Dtos.Reports;

namespace Application.Interfaces.Services;

public interface IReportService
{
    Task<SessionReportDto> GetSessionReportAsync(DateRangeRequest request, CancellationToken cancellationToken = default);
    Task<SalesReportDto> GetSalesReportAsync(DateRangeRequest request, CancellationToken cancellationToken = default);
    Task<OutgoingsReportDto> GetOutgoingsReportAsync(DateRangeRequest request, CancellationToken cancellationToken = default);
    Task<ProfitReportDto> GetProfitReportAsync(DateRangeRequest request, CancellationToken cancellationToken = default);
    Task<LedgerDto> GetLedgerAsync(LedgerRequest request, CancellationToken cancellationToken = default);
}
