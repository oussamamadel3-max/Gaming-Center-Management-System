namespace Application.Dtos.Reports;

public class LedgerRequest
{
    public DateTimeOffset FromUtc { get; set; }
    public DateTimeOffset ToUtc { get; set; }
    public LedgerTransactionType? Type { get; set; }
}
