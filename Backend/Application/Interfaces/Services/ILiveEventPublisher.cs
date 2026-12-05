namespace Application.Interfaces.Services;

/// <summary>
/// Pushes non-financial live events. Store updates reach only the center group.
/// Account events also reach the system owner and never include amounts or operational rows.
/// </summary>
public interface ILiveEventPublisher
{
    /// <summary>Tells one center to reload an area. The payload is the area name only.</summary>
    Task PublishStoreDataUpdatedAsync(Guid centerId, string area, CancellationToken cancellationToken = default);

    /// <summary>
    /// Sends <paramref name="eventName"/> to <c>tenant:{centerId}</c> and <c>owner:accounts</c>.
    /// The payload is the customer user id only.
    /// </summary>
    Task PublishAccountEventAsync(string eventName, string userId, Guid centerId, CancellationToken cancellationToken = default);
}

/// <summary>Used when no hub is registered. Completes without sending.</summary>
public sealed class NullLiveEventPublisher : ILiveEventPublisher
{
    public static readonly NullLiveEventPublisher Instance = new();

    public Task PublishStoreDataUpdatedAsync(Guid centerId, string area, CancellationToken cancellationToken = default)
        => Task.CompletedTask;

    public Task PublishAccountEventAsync(string eventName, string userId, Guid centerId, CancellationToken cancellationToken = default)
        => Task.CompletedTask;
}
