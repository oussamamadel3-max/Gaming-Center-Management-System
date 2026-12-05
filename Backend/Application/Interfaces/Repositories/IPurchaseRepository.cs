using Domain.Entities.Gaming;

namespace Application.Interfaces.Repositories;

public interface IPurchaseRepository : IRepository<Purchase>
{
    Task<Purchase?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<Purchase?> GetByIdForCenterAsync(Guid id, Guid centerId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<Purchase>> GetByCenterInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, CancellationToken cancellationToken = default);

    /// <summary>One page of purchases in the range, newest first. The count is the full range.</summary>
    Task<(IReadOnlyList<Purchase> Items, int TotalCount)> GetPageByCenterInRangeAsync(Guid centerId, DateTimeOffset fromUtc, DateTimeOffset toUtc, int skip, int take, CancellationToken cancellationToken = default);
}
