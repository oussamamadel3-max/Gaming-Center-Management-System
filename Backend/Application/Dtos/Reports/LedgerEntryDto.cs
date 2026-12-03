namespace Application.Dtos.Reports;

public class LedgerEntryDto
{
    public Guid Id { get; set; }
    public DateTimeOffset DateUtc { get; set; }
    public LedgerTransactionType Type { get; set; }
    public decimal Amount { get; set; }
    public string Description { get; set; } = string.Empty;
}
