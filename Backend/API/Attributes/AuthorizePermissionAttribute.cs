using Application.Exceptions;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Mvc.Filters;

namespace API.Attributes;

[AttributeUsage(AttributeTargets.Class | AttributeTargets.Method, AllowMultiple = true)]
public sealed class AuthorizePermissionAttribute : Attribute, IAuthorizationFilter
{
    private readonly string[] _requiredPermissions;

    public AuthorizePermissionAttribute(params string[] requiredPermissions)
    {
        _requiredPermissions = requiredPermissions ?? Array.Empty<string>();
    }

    public void OnAuthorization(AuthorizationFilterContext context)
    {
        var user = context.HttpContext.User;
        if (user?.Identity?.IsAuthenticated != true)
            throw new UnauthorizedAppException();

        if (_requiredPermissions.Length == 0)
            return;

        var gate = context.HttpContext.RequestServices.GetService<IPermissionGate>();
        if (gate is not null)
        {
            gate.EnsureAll(_requiredPermissions);
            return;
        }

        var permissions = user.Claims
            .Where(c => c.Type is "permissions" or "permission")
            .Select(c => c.Value)
            .ToHashSet(StringComparer.OrdinalIgnoreCase);

        if (!_requiredPermissions.All(permissions.Contains))
            throw new ForbiddenException();
    }
}
