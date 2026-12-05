namespace Application.Interfaces.Services;

/// <summary>
/// Reserves an idempotency key before a create, then stores the successful payload for replay.
/// </summary>
public interface IIdempotencyStore
{
    /// <summary>
    /// Reserves <paramref name="key"/> inside <paramref name="scope"/>.
    /// Returns stored JSON when the same body already completed. Returns null when this caller owns a new reservation.
    /// </summary>
    Task<string?> BeginAsync(string scope, string key, string requestHash, CancellationToken cancellationToken = default);

    /// <summary>Stores the successful response for a reservation this caller owns.</summary>
    Task CompleteAsync(
        string scope,
        string key,
        string resourceType,
        string resourceId,
        string responseJson,
        CancellationToken cancellationToken = default);

    /// <summary>Deletes an unfinished reservation so a failed create can be retried with the same key.</summary>
    Task AbandonAsync(string scope, string key, CancellationToken cancellationToken = default);
}
