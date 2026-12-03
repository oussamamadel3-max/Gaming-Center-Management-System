namespace Application.Dtos.Sales;

public class CreateSaleRequest
{
    public Guid? GamingSessionId { get; set; }
    public List<SaleItemRequest> Items { get; set; } = new();
}
