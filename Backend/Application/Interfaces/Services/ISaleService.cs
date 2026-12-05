using Application.Common.Paging;
using Application.Dtos.Sales;

namespace Application.Interfaces.Services;

public interface ISaleService
{
    Task<SaleDto> CreateAsync(CreateSaleRequest request, CancellationToken cancellationToken = default);
    Task<SaleDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);

    /// <summary>One page of sales in the UTC range. The default range is the last 30 days.</summary>
    Task<PagedResult<SaleDto>> ListAsync(DateTimeOffset? fromUtc, DateTimeOffset? toUtc, PageRequest page, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<ItemSuggestionDto>> SuggestItemsAsync(string prefix, CancellationToken cancellationToken = default);
}
