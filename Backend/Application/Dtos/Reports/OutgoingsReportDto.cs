using Domain.Enums;

namespace Application.Dtos.Reports;

public class OutgoingsReportDto
{
    public decimal TotalPurchases { get; set; }
    public decimal TotalExpenses { get; set; }
    public decimal TotalOutgoings => TotalPurchases + TotalExpenses;
    public IReadOnlyList<PurchasesByCategoryDto> PurchasesByCategory { get; set; } = Array.Empty<PurchasesByCategoryDto>();
    public IReadOnlyList<ExpensesByCategoryDto> ExpensesByCategory { get; set; } = Array.Empty<ExpensesByCategoryDto>();
}

public class PurchasesByCategoryDto
{
    public SaleItemCategory Category { get; set; }
    public decimal TotalAmount { get; set; }
}

public class ExpensesByCategoryDto
{
    public ExpenseCategory Category { get; set; }
    public decimal TotalAmount { get; set; }
}
