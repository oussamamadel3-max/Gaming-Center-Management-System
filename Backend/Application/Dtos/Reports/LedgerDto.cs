namespace Application.Dtos.Reports;

public class LedgerDto
{
    public List<LedgerEntryDto> Entries { get; set; } = new();

    public decimal TotalPlaySessionIncome { get; set; }
    public decimal TotalSalesIncome { get; set; }
    public decimal TotalPurchases { get; set; }
    public decimal TotalOperationalExpenses { get; set; }

    public decimal TotalIncome => TotalPlaySessionIncome + TotalSalesIncome;
    public decimal TotalOutgoings => TotalPurchases + TotalOperationalExpenses;
    public decimal NetProfit => TotalIncome - TotalOutgoings;
}
