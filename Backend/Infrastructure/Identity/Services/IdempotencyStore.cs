using Application.Exceptions;
using Application.Interfaces.Services;
using Domain.Entities.Gaming;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Npgsql;

namespace Infrastructure.Identity.Services;

/// <summary>
/// Commits idempotency rows on their own context so a reservation survives the business transaction that follows.
/// </summary>
public class IdempotencyStore : IIdempotencyStore
{
    private readonly IServiceScopeFactory _scopes;

    public IdempotencyStore(IServiceScopeFactory scopes)
    {
        _scopes = scopes;
    }

    /// <inheritdoc />
    public async Task<string?> BeginAsync(string scope, string key, string requestHash, CancellationToken cancellationToken = default)
    {
        try
        {
            await using var dbScope = _scopes.CreateAsyncScope();
            var db = dbScope.ServiceProvider.GetRequiredService<AppDbContext>();
            db.IdempotencyRecords.Add(new IdempotencyRecord
            {
                Id = Guid.NewGuid(),
                Scope = scope,
                Key = key,
                RequestHash = requestHash,
                CreatedAtUtc = DateTimeOffset.UtcNow
            });
            await db.SaveChangesAsync(cancellationToken);
            return null;
        }
        catch (DbUpdateException ex) when (IsUniqueViolation(ex))
        {
            return await WaitForExistingAsync(scope, key, requestHash, cancellationToken);
        }
    }

    /// <inheritdoc />
    public async Task CompleteAsync(
        string scope,
        string key,
        string resourceType,
        string resourceId,
        string responseJson,
        CancellationToken cancellationToken = default)
    {
        await using var dbScope = _scopes.CreateAsyncScope();
        var db = dbScope.ServiceProvider.GetRequiredService<AppDbContext>();
        await db.IdempotencyRecords
            .Where(r => r.Scope == scope && r.Key == key && r.ResponseJson == null)
            .ExecuteUpdateAsync(setters => setters
                .SetProperty(r => r.ResourceType, resourceType)
                .SetProperty(r => r.ResourceId, resourceId)
                .SetProperty(r => r.ResponseJson, responseJson), cancellationToken);
    }

    /// <inheritdoc />
    public async Task AbandonAsync(string scope, string key, CancellationToken cancellationToken = default)
    {
        await using var dbScope = _scopes.CreateAsyncScope();
        var db = dbScope.ServiceProvider.GetRequiredService<AppDbContext>();
        await db.IdempotencyRecords
            .Where(r => r.Scope == scope && r.Key == key && r.ResponseJson == null)
            .ExecuteDeleteAsync(cancellationToken);
    }

    private async Task<string?> WaitForExistingAsync(
        string scope,
        string key,
        string requestHash,
        CancellationToken cancellationToken)
    {
        for (var attempt = 0; attempt < 20; attempt++)
        {
            await using var dbScope = _scopes.CreateAsyncScope();
            var db = dbScope.ServiceProvider.GetRequiredService<AppDbContext>();
            var row = await db.IdempotencyRecords.AsNoTracking()
                .SingleOrDefaultAsync(r => r.Scope == scope && r.Key == key, cancellationToken);

            if (row is null)
                throw new ConflictException("تعذر حجز مفتاح منع التكرار.", "IDEMPOTENCY_MISMATCH");

            if (!string.Equals(row.RequestHash, requestHash, StringComparison.Ordinal))
                throw new ConflictException("مفتاح منع التكرار مستخدم لطلب مختلف.", "IDEMPOTENCY_MISMATCH");

            if (!string.IsNullOrEmpty(row.ResponseJson))
                return row.ResponseJson;

            await Task.Delay(100, cancellationToken);
        }

        throw new ConflictException("الطلب السابق بهذا المفتاح ما زال قيد المعالجة.", "IDEMPOTENCY_IN_PROGRESS");
    }

    private static bool IsUniqueViolation(DbUpdateException exception)
        => exception.InnerException is PostgresException postgres && postgres.SqlState == PostgresErrorCodes.UniqueViolation;
}
