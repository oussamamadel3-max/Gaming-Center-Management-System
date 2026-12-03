using Domain.Enums;

namespace Application.Dtos.Sales;

public class ItemSuggestionDto
{
    public string ItemName { get; set; } = string.Empty;
    public SaleItemCategory Category { get; set; }
}
