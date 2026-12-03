using Application.Interfaces.Repositories;
using Domain.Entities.Gaming;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace Infrastructure.Repositories;

public class CenterRepository : Repository<Center>, ICenterRepository
{
    public CenterRepository(AppDbContext context) : base(context)
    {
    }

    public Task<Center?> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking().FirstOrDefaultAsync(c => c.Id == id, cancellationToken);

    public Task<bool> ExistsByNameAsync(string centerName, CancellationToken cancellationToken = default)
        => DbSet.AsNoTracking().AnyAsync(c => c.CenterName == centerName, cancellationToken);
}
