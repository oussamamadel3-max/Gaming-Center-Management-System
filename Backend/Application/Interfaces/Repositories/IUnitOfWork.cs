namespace Application.Interfaces.Repositories;

public interface IUnitOfWork
{
    ICenterRepository Centers { get; }
    IDeviceRepository Devices { get; }
    IGamingSessionRepository GamingSessions { get; }
    ISaleRepository Sales { get; }
    IPurchaseRepository Purchases { get; }
    IExpenseRepository Expenses { get; }

    IRepository<T> GetRepository<T>() where T : class;

    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);

    /// <summary>Optional audit-aware save; Infrastructure may enrich audit metadata.</summary>
    Task<int> SaveWithAuditAsync(CancellationToken cancellationToken = default);
}
