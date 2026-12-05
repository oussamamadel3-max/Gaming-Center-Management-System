using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Application.Common.Security;
using Application.Exceptions;
using Application.Interfaces.Services;

namespace Application.Services.Idempotency;

/// <summary>Outcome of an idempotent create. <see cref="IsReplay"/> is true when the stored payload was returned.</summary>
public sealed class IdempotentOutcome<T>
{
    public required T Value { get; init; }
    public bool IsReplay { get; init; }
}

/// <summary>
/// Requires <c>Idempotency-Key</c> and replays a completed create instead of inserting a second row.
/// </summary>
public interface IIdempotentCreate
{
    /// <summary>Create scoped to the authenticated center.</summary>
    Task<IdempotentOutcome<T>> ExecuteForCenterAsync<T>(
        string? key,
        object request,
        string resourceType,
        Func<Task<(string ResourceId, T Payload)>> action,
        CancellationToken cancellationToken = default);

    /// <summary>Create scoped to the system owner. The scope is the constant <c>system-owner</c>.</summary>
    Task<IdempotentOutcome<T>> ExecuteForSystemOwnerAsync<T>(
        string? key,
        object request,
        string resourceType,
        Func<Task<(string ResourceId, T Payload)>> action,
        CancellationToken cancellationToken = default);
}

/// <inheritdoc />
public class IdempotentCreate : IIdempotentCreate
{
    public const string SystemOwnerScope = "system-owner";

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase
    };

    private readonly IIdempotencyStore _store;
    private readonly ICurrentUser _currentUser;

    public IdempotentCreate(IIdempotencyStore store, ICurrentUser currentUser)
    {
        _store = store;
        _currentUser = currentUser;
    }

    /// <inheritdoc />
    public Task<IdempotentOutcome<T>> ExecuteForCenterAsync<T>(
        string? key,
        object request,
        string resourceType,
        Func<Task<(string ResourceId, T Payload)>> action,
        CancellationToken cancellationToken = default)
    {
        if (_currentUser.CenterId is not Guid centerId)
            throw new ForbiddenException("غير مصرح بالوصول إلى بيانات هذا المركز.");

        return ExecuteAsync(centerId.ToString("D"), key, request, resourceType, action, cancellationToken);
    }

    /// <inheritdoc />
    public Task<IdempotentOutcome<T>> ExecuteForSystemOwnerAsync<T>(
        string? key,
        object request,
        string resourceType,
        Func<Task<(string ResourceId, T Payload)>> action,
        CancellationToken cancellationToken = default)
        => ExecuteAsync(SystemOwnerScope, key, request, resourceType, action, cancellationToken);

    private async Task<IdempotentOutcome<T>> ExecuteAsync<T>(
        string scope,
        string? key,
        object request,
        string resourceType,
        Func<Task<(string ResourceId, T Payload)>> action,
        CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(key))
            throw new BadRequestException("ترويسة Idempotency-Key مطلوبة.");

        var hash = Hash(request);
        var existing = await _store.BeginAsync(scope, key.Trim(), hash, cancellationToken);
        if (existing is not null)
        {
            var replay = JsonSerializer.Deserialize<T>(existing, JsonOptions)
                ?? throw new ConflictException("تعذر قراءة نتيجة الطلب السابقة.", "IDEMPOTENCY_MISMATCH");
            return new IdempotentOutcome<T> { Value = replay, IsReplay = true };
        }

        var created = false;
        try
        {
            var (resourceId, payload) = await action();
            created = true;
            await _store.CompleteAsync(
                scope,
                key.Trim(),
                resourceType,
                resourceId,
                JsonSerializer.Serialize(payload, JsonOptions),
                cancellationToken);
            return new IdempotentOutcome<T> { Value = payload, IsReplay = false };
        }
        catch
        {
            if (!created)
                await _store.AbandonAsync(scope, key.Trim(), cancellationToken);
            throw;
        }
    }

    private static string Hash(object request)
    {
        var json = JsonSerializer.Serialize(request, request.GetType(), JsonOptions);
        var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(json));
        return Convert.ToHexString(bytes);
    }
}
