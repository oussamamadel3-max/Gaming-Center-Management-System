using Domain.Entities.Gaming;

namespace Application.Interfaces.Repositories;

public interface ICenterRepository : IRepository<Center>
{
    Task<Center?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<bool> ExistsByNameAsync(string centerName, CancellationToken cancellationToken = default);

    /// <summary>
    /// Atomically writes the subscription window when <paramref name="expectedUpdatedAt"/> matches the stored value.
    /// Returns the number of rows updated (0 when the center is missing or the version does not match).
    /// Does not change <c>IsActive</c>.
    /// </summary>
    Task<int> SetSubscriptionWindowAsync(
        Guid centerId,
        DateTimeOffset startUtc,
        DateTimeOffset endUtc,
        DateTimeOffset? expectedUpdatedAt,
        CancellationToken cancellationToken = default);
}
