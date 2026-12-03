using Domain.Enums;

namespace Application.Dtos.Sales;

public class SaleDto
{
    public Guid Id { get; set; }
    public Guid CenterId { get; set; }
    public long SaleNumber { get; set; }
    public Guid? GamingSessionId { get; set; }
    public DateTimeOffset SaleDateTimeUtc { get; set; }
    public decimal TotalAmount { get; set; }
    public IReadOnlyList<SaleItemDto> Items { get; set; } = Array.Empty<SaleItemDto>();
}

public class SaleItemDto
{
    public Guid Id { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public SaleItemCategory Category { get; set; }
    public int Quantity { get; set; }
    public decimal UnitPrice { get; set; }
    public decimal LineTotal { get; set; }
}
