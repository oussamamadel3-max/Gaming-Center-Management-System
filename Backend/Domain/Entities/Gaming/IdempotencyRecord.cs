namespace Domain.Entities.Gaming;

/// <summary>
/// Stored result of one create request identified by an <c>Idempotency-Key</c>.
/// A repeated key with the same body returns <see cref="ResponseJson"/> instead of inserting again.
/// </summary>
public class IdempotencyRecord
{
    public Guid Id { get; set; }

    /// <summary>Center id, or <c>system-owner</c> for account creation.</summary>
    public string Scope { get; set; } = string.Empty;

    /// <summary>Client-supplied <c>Idempotency-Key</c> header value.</summary>
    public string Key { get; set; } = string.Empty;

    /// <summary>SHA-256 hex of the request body. A different hash for the same key is a conflict.</summary>
    public string RequestHash { get; set; } = string.Empty;

    /// <summary>Created resource kind, such as <c>sale</c> or <c>account</c>. Null until the create finishes.</summary>
    public string? ResourceType { get; set; }

    /// <summary>Identifier of the created resource. Null until the create finishes.</summary>
    public string? ResourceId { get; set; }

    /// <summary>JSON snapshot of the created DTO. Null while the first request is still running.</summary>
    public string? ResponseJson { get; set; }

    /// <summary>UTC time the key was reserved.</summary>
    public DateTimeOffset CreatedAtUtc { get; set; }
}
