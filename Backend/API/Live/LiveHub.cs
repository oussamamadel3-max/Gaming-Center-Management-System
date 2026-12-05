using System.Security.Claims;
using Application.Common.Permissions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace API.Live;

/// <summary>
/// Live channel. Group membership comes from the JWT only. Clients cannot choose a group.
/// Tokens in the query string are ignored by JWT bearer setup.
/// </summary>
[Authorize]
public class LiveHub : Hub
{
    public const string OwnerGroup = "owner:accounts";

    /// <summary>Center group name. <paramref name="centerId"/> is the tenant id.</summary>
    public static string TenantGroup(Guid centerId) => $"tenant:{centerId:D}";

    /// <inheritdoc />
    public override async Task OnConnectedAsync()
    {
        var user = Context.User;
        if (user?.Identity?.IsAuthenticated != true)
        {
            Context.Abort();
            return;
        }

        if (IsSystemOwner(user))
        {
            await Groups.AddToGroupAsync(Context.ConnectionId, OwnerGroup);
        }
        else if (Guid.TryParse(user.FindFirstValue("center_id"), out var centerId))
        {
            await Groups.AddToGroupAsync(Context.ConnectionId, TenantGroup(centerId));
        }
        else
        {
            Context.Abort();
            return;
        }

        await base.OnConnectedAsync();
    }

    private static bool IsSystemOwner(ClaimsPrincipal user)
    {
        if (string.Equals(user.FindFirstValue("is_service_provider"), "true", StringComparison.OrdinalIgnoreCase))
            return true;

        if (user.IsInRole("ServiceProvider"))
            return true;

        return user.Claims.Any(c =>
            (c.Type == "permissions" || c.Type == "permission")
            && string.Equals(c.Value, SystemPermissions.ServiceProvider.ManageCenters, StringComparison.OrdinalIgnoreCase));
    }
}
