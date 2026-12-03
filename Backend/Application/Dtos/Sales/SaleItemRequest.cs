using Domain.Enums;

namespace Application.Dtos.Sales;

public class SaleItemRequest
{
    public string ItemName { get; set; } = string.Empty;
    public SaleItemCategory Category { get; set; }
    public int Quantity { get; set; }
    public decimal UnitPrice { get; set; }
}
