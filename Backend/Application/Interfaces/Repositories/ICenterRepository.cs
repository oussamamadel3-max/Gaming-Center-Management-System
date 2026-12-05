using Domain.Entities.Gaming;

namespace Application.Interfaces.Repositories;

public interface ICenterRepository : IRepository<Center>
{
    Task<Center?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<bool> ExistsByNameAsync(string centerName, CancellationToken cancellationToken = default);

    /// <summary>
    /// Atomically writes the subscription window for one center.
    /// Returns the number of rows updated (0 when the center does not exist).
    /// Does not change <c>IsActive</c>.
    /// </summary>
    Task<int> SetSubscriptionWindowAsync(
        Guid centerId,
        DateTimeOffset startUtc,
        DateTimeOffset endUtc,
        CancellationToken cancellationToken = default);
}
