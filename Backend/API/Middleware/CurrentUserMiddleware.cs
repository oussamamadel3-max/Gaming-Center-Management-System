namespace API.Middleware;

/// <summary>
/// Pass-through middleware reserved for request-scoped current-user enrichment.
/// Claims are read by <see cref="Infrastructure.Identity.Services.CurrentUserService"/>.
/// </summary>
public class CurrentUserMiddleware
{
    private readonly RequestDelegate _next;

    public CurrentUserMiddleware(RequestDelegate next)
    {
        _next = next;
    }

    public Task InvokeAsync(HttpContext context) => _next(context);
}
