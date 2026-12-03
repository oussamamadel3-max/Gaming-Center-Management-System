using API.Extensions;
using API.Infrastructure;

namespace API.Middleware;

public class CsrfValidationMiddleware
{
    private readonly RequestDelegate _next;
    private const string CsrfHeaderName = "X-CSRF-TOKEN";
    private const string CsrfCookieName = JwtAuthenticationExtensions.CsrfCookieName;

    public CsrfValidationMiddleware(RequestDelegate next)
    {
        _next = next;
    }

    public async Task InvokeAsync(HttpContext context, IWebHostEnvironment environment, IConfiguration configuration)
    {
        var disableCsrf = (environment.IsDevelopment() || environment.IsEnvironment("Testing"))
            && configuration.GetValue("Auth:DisableCsrfValidation", true);

        if (disableCsrf)
        {
            await _next(context);
            return;
        }

        var method = context.Request.Method;
        if (HttpMethods.IsGet(method) ||
            HttpMethods.IsHead(method) ||
            HttpMethods.IsOptions(method) ||
            HttpMethods.IsTrace(method))
        {
            await _next(context);
            return;
        }

        var path = context.Request.Path.Value ?? string.Empty;
        if (path.StartsWith("/api/Auth/login", StringComparison.OrdinalIgnoreCase) ||
            path.StartsWith("/api/Auth/refresh", StringComparison.OrdinalIgnoreCase) ||
            path.StartsWith("/health", StringComparison.OrdinalIgnoreCase))
        {
            await _next(context);
            return;
        }

        // CSRF only matters for the cookie-based (web) auth flow, where the browser attaches
        // the access_token cookie automatically on cross-site requests. A request authenticated
        // purely via a Bearer header (mobile/Flutter) requires the client to deliberately attach
        // it, which a cross-site attacker page cannot do, so it is exempt from this check.
        if (!context.Request.Cookies.ContainsKey(JwtAuthenticationExtensions.AccessTokenCookieName))
        {
            await _next(context);
            return;
        }

        if (!context.Request.Headers.TryGetValue(CsrfHeaderName, out var headerValues))
        {
            await ApiResponse.Error("رمز CSRF مفقود.", "CSRF_MISSING", status: StatusCodes.Status403Forbidden)
                .ExecuteAsync(context);
            return;
        }

        var headerToken = headerValues.ToString();
        if (!context.Request.Cookies.TryGetValue(CsrfCookieName, out var cookieToken) ||
            string.IsNullOrWhiteSpace(headerToken) ||
            !string.Equals(headerToken, cookieToken, StringComparison.Ordinal))
        {
            await ApiResponse.Error("رمز CSRF غير صالح.", "CSRF_INVALID", status: StatusCodes.Status403Forbidden)
                .ExecuteAsync(context);
            return;
        }

        await _next(context);
    }
}
