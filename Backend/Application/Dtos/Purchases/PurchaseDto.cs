using Domain.Enums;

namespace Application.Dtos.Purchases;

public class PurchaseDto
{
    public Guid Id { get; set; }
    public Guid CenterId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public SaleItemCategory Category { get; set; }
    public decimal TotalPaidAmount { get; set; }
    public DateTimeOffset PurchaseDateTimeUtc { get; set; }
    public string? Description { get; set; }
}
