namespace Application.Common.Security;

/// <summary>
/// Half-open subscription interval [start, end). Both ends must be set.
/// </summary>
public static class SubscriptionWindow
{
    /// <summary>
    /// True only when both bounds exist and <paramref name="utcNow"/> is inside [start, end).
    /// </summary>
    public static bool IsOpen(DateTimeOffset? startUtc, DateTimeOffset? endUtc, DateTimeOffset utcNow)
        => startUtc is not null
           && endUtc is not null
           && startUtc.Value <= utcNow
           && utcNow < endUtc.Value;
}
