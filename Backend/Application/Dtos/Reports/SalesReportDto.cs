using Domain.Enums;

namespace Application.Dtos.Reports;

public class SalesReportDto
{
    public decimal TotalSales { get; set; }
    public decimal SessionLinkedSales { get; set; }
    public decimal IndependentSales { get; set; }
    public IReadOnlyList<SalesByItemDto> ByItem { get; set; } = Array.Empty<SalesByItemDto>();
    public IReadOnlyList<SalesByCategoryDto> ByCategory { get; set; } = Array.Empty<SalesByCategoryDto>();
}

public class SalesByItemDto
{
    public string ItemName { get; set; } = string.Empty;
    public decimal TotalAmount { get; set; }
    public int Quantity { get; set; }
}

public class SalesByCategoryDto
{
    public SaleItemCategory Category { get; set; }
    public decimal TotalAmount { get; set; }
}
