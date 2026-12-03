using Application.Interfaces.Repositories;
using Infrastructure.Persistence;

namespace Infrastructure.Repositories;

public class UnitOfWork : IUnitOfWork
{
    private readonly AppDbContext _context;
    private readonly Dictionary<Type, object> _repositories = new();

    public UnitOfWork(
        AppDbContext context,
        ICenterRepository centers,
        IDeviceRepository devices,
        IGamingSessionRepository gamingSessions,
        ISaleRepository sales,
        IPurchaseRepository purchases,
        IExpenseRepository expenses)
    {
        _context = context;
        Centers = centers;
        Devices = devices;
        GamingSessions = gamingSessions;
        Sales = sales;
        Purchases = purchases;
        Expenses = expenses;
    }

    public ICenterRepository Centers { get; }
    public IDeviceRepository Devices { get; }
    public IGamingSessionRepository GamingSessions { get; }
    public ISaleRepository Sales { get; }
    public IPurchaseRepository Purchases { get; }
    public IExpenseRepository Expenses { get; }

    public IRepository<T> GetRepository<T>() where T : class
    {
        var type = typeof(T);
        if (_repositories.TryGetValue(type, out var existing))
            return (IRepository<T>)existing;

        var repo = new Repository<T>(_context);
        _repositories[type] = repo;
        return repo;
    }

    public Task<int> SaveChangesAsync(CancellationToken cancellationToken = default)
        => _context.SaveChangesAsync(cancellationToken);

    public Task<int> SaveWithAuditAsync(CancellationToken cancellationToken = default)
        => _context.SaveChangesAsync(cancellationToken);
}
