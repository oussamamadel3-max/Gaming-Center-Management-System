using Application.Dtos.Sales;

namespace Application.Interfaces.Services;

public interface ISaleService
{
    Task<SaleDto> CreateAsync(CreateSaleRequest request, CancellationToken cancellationToken = default);
    Task<SaleDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<SaleDto>> ListAsync(DateTimeOffset? fromUtc = null, DateTimeOffset? toUtc = null, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<ItemSuggestionDto>> SuggestItemsAsync(string prefix, CancellationToken cancellationToken = default);
}
