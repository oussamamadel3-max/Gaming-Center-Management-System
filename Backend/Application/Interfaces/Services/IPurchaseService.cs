using Application.Common.Paging;
using Application.Dtos.Purchases;

namespace Application.Interfaces.Services;

public interface IPurchaseService
{
    Task<PurchaseDto> CreateAsync(CreatePurchaseRequest request, CancellationToken cancellationToken = default);
    Task<PurchaseDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);

    /// <summary>One page of purchases in the UTC range. The default range is the last 30 days.</summary>
    Task<PagedResult<PurchaseDto>> ListAsync(DateTimeOffset? fromUtc, DateTimeOffset? toUtc, PageRequest page, CancellationToken cancellationToken = default);
}
