using Domain.Entities.Gaming;

namespace Application.Interfaces.Repositories;

public interface ICenterRepository : IRepository<Center>
{
    Task<Center?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default);
    Task<bool> ExistsByNameAsync(string centerName, CancellationToken cancellationToken = default);
}
