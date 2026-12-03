using Domain.Enums;

namespace Domain.Entities.Gaming;

public class SaleItem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid SaleId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public SaleItemCategory Category { get; set; }
    public int Quantity { get; set; }
    public decimal UnitPrice { get; set; }
    public decimal LineTotal { get; set; }

    public Sale? Sale { get; set; }
}
