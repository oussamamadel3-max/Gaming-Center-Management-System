using Application.Common.Security;
using Domain.Common;
using Domain.Entities;
using Domain.Interfaces;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;

namespace Infrastructure.Persistence;

/// <summary>
/// Stamps BaseEntity audit fields and optionally appends AuditLog rows for IAuditableEntity changes.
/// </summary>
public class AuditInterceptor : SaveChangesInterceptor
{
    private readonly ICurrentUser _currentUser;

    public AuditInterceptor(ICurrentUser currentUser)
    {
        _currentUser = currentUser;
    }

    public override InterceptionResult<int> SavingChanges(DbContextEventData eventData, InterceptionResult<int> result)
    {
        Apply(eventData.Context);
        return base.SavingChanges(eventData, result);
    }

    public override ValueTask<InterceptionResult<int>> SavingChangesAsync(
        DbContextEventData eventData,
        InterceptionResult<int> result,
        CancellationToken cancellationToken = default)
    {
        Apply(eventData.Context);
        return base.SavingChangesAsync(eventData, result, cancellationToken);
    }

    private void Apply(DbContext? context)
    {
        if (context is null)
            return;

        var now = DateTimeOffset.UtcNow;
        var userName = _currentUser.UserName;
        var userId = _currentUser.UserId;

        foreach (var entry in context.ChangeTracker.Entries<BaseEntity>())
        {
            if (entry.State == EntityState.Added)
            {
                entry.Entity.CreatedAt = now;
                entry.Entity.CreatedBy ??= userName;
            }
            else if (entry.State == EntityState.Modified)
            {
                entry.Entity.UpdatedAt = now;
                entry.Entity.UpdatedBy = userName;
            }
        }

        // Materialized before iterating: context.Set<AuditLog>().Add(...) below tracks a new
        // entity on this same ChangeTracker, which would otherwise invalidate a lazy enumeration
        // of ChangeTracker.Entries() mid-loop (DEF-09).
        foreach (var entry in context.ChangeTracker.Entries()
                     .Where(e => e.Entity is IAuditableEntity &&
                                 (e.State == EntityState.Added || e.State == EntityState.Modified || e.State == EntityState.Deleted))
                     .ToList())
        {
            var auditable = (IAuditableEntity)entry.Entity;
            context.Set<AuditLog>().Add(new AuditLog
            {
                UserId = userId,
                UserName = userName,
                Action = entry.State.ToString(),
                EntityName = entry.Entity.GetType().Name,
                RecordId = auditable.GetPrimaryKey(),
                RecordGuid = auditable.GetPrimaryGuid(),
                CenterId = _currentUser.CenterId,
                CreatedAtUtc = now,
                Outcome = "Success"
            });
        }
    }
}
