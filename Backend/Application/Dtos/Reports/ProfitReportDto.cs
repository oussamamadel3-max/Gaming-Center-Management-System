namespace Application.Dtos.Reports;

public class ProfitReportDto
{
    public decimal PlayRevenue { get; set; }
    public decimal SalesRevenue { get; set; }
    public decimal TotalIncome => PlayRevenue + SalesRevenue;
    public decimal TotalPurchases { get; set; }
    public decimal TotalExpenses { get; set; }
    public decimal TotalOutgoings => TotalPurchases + TotalExpenses;
    public decimal NetProfit => TotalIncome - TotalOutgoings;
}
