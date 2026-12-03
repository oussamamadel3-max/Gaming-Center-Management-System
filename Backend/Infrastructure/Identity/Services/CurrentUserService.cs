using System.Security.Claims;
using Application.Common.Permissions;
using Application.Common.Security;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Http;

namespace Infrastructure.Identity.Services;

public class CurrentUserService : ICurrentUserService, ICurrentUser
{
    private readonly IHttpContextAccessor _httpContextAccessor;

    public CurrentUserService(IHttpContextAccessor httpContextAccessor)
    {
        _httpContextAccessor = httpContextAccessor;
    }

    private ClaimsPrincipal? Principal => _httpContextAccessor.HttpContext?.User;

    public bool IsAuthenticated => Principal?.Identity?.IsAuthenticated == true;

    public string? UserId =>
        Principal?.FindFirstValue("userId")
        ?? Principal?.FindFirstValue(ClaimTypes.NameIdentifier)
        ?? Principal?.FindFirstValue("sub");

    public string? UserName =>
        Principal?.FindFirstValue(ClaimTypes.Name)
        ?? Principal?.FindFirstValue("unique_name")
        ?? Principal?.Identity?.Name;

    public Guid? CenterId
    {
        get
        {
            var raw = Principal?.FindFirstValue("center_id");
            return Guid.TryParse(raw, out var id) ? id : null;
        }
    }

    public bool IsServiceProvider
    {
        get
        {
            if (!IsAuthenticated)
                return false;

            if (string.Equals(Principal?.FindFirstValue("is_service_provider"), "true", StringComparison.OrdinalIgnoreCase))
                return true;

            if (Principal?.IsInRole("ServiceProvider") == true)
                return true;

            return Principal?.Claims
                .Where(c => c.Type == "permissions" || c.Type == "permission")
                .Any(c => string.Equals(c.Value, SystemPermissions.ServiceProvider.ManageCenters, StringComparison.OrdinalIgnoreCase))
                == true;
        }
    }
}
