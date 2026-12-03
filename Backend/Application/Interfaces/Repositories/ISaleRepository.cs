using Domain.Entities.Gaming;

namespace Application.Interfaces.Repositories;

public interface ISaleRepository : IRepository<Sale>
{
    Task<Sale?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<Sale?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default);
    Task<long> NextSaleNumberAsync(Guid centerId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<Sale>> GetByCenterInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, CancellationToken cancellationToken = default);
    /// <summary>
    /// Returns sale headers (without line items) for the given center and UTC date range.
    /// </summary>
    Task<IReadOnlyList<Sale>> GetHeadersByCenterInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<(string ItemName, Domain.Enums.SaleItemCategory Category)>> SuggestItemsAsync(Guid centerId, string prefix, int take = 10, CancellationToken cancellationToken = default);
}
