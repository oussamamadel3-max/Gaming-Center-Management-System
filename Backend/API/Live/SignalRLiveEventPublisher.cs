using Application.Interfaces.Services;
using Microsoft.AspNetCore.SignalR;

namespace API.Live;

/// <summary>Sends live events through <see cref="LiveHub"/>. Account payloads contain only the user id.</summary>
public class SignalRLiveEventPublisher : ILiveEventPublisher
{
    private readonly IHubContext<LiveHub> _hub;

    public SignalRLiveEventPublisher(IHubContext<LiveHub> hub)
    {
        _hub = hub;
    }

    /// <inheritdoc />
    public Task PublishStoreDataUpdatedAsync(Guid centerId, string area, CancellationToken cancellationToken = default)
        => _hub.Clients.Group(LiveHub.TenantGroup(centerId))
            .SendAsync("StoreDataUpdated", new StoreDataUpdatedPayload(area), cancellationToken);

    /// <inheritdoc />
    public Task PublishAccountEventAsync(string eventName, string userId, Guid centerId, CancellationToken cancellationToken = default)
    {
        var payload = new AccountEventPayload(userId);
        return Task.WhenAll(
            _hub.Clients.Group(LiveHub.TenantGroup(centerId)).SendAsync(eventName, payload, cancellationToken),
            _hub.Clients.Group(LiveHub.OwnerGroup).SendAsync(eventName, payload, cancellationToken));
    }

    /// <summary>Area name only. No amounts.</summary>
    public sealed record StoreDataUpdatedPayload(string Area);

    /// <summary>Customer user id only. No amounts and no operational rows.</summary>
    public sealed record AccountEventPayload(string UserId);
}
