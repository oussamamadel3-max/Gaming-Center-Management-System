using System.Security.Cryptography;
using System.Text;
using API.Infrastructure;
using Application.Options;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;

namespace API.Extensions;

public static class JwtAuthenticationExtensions
{
    public const string AccessTokenCookieName = "access_token";
    public const string RefreshTokenCookieName = "refresh_token";
    public const string CsrfCookieName = "csrf_token";

    public static IServiceCollection AddJwtAuthentication(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        var jwt = configuration.GetSection(JwtOptions.SectionName).Get<JwtOptions>()
            ?? throw new InvalidOperationException("Jwt configuration is missing.");

        if (string.IsNullOrWhiteSpace(jwt.SigningKey) || jwt.SigningKey.Length < 32)
            throw new InvalidOperationException("Jwt:SigningKey must be at least 32 characters.");

        System.IdentityModel.Tokens.Jwt.JwtSecurityTokenHandler.DefaultMapInboundClaims = false;

        services.AddAuthentication(options =>
            {
                options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
                options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
            })
            .AddJwtBearer(options =>
            {
                options.TokenValidationParameters = new TokenValidationParameters
                {
                    ValidateIssuer = true,
                    ValidateAudience = true,
                    ValidateLifetime = true,
                    ValidateIssuerSigningKey = true,
                    ValidIssuer = jwt.Issuer,
                    ValidAudience = jwt.Audience,
                    IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.SigningKey)),
                    ClockSkew = TimeSpan.Zero,
                    NameClaimType = "unique_name",
                    RoleClaimType = "role"
                };

                options.Events = new JwtBearerEvents
                {
                    OnMessageReceived = context =>
                    {
                        if (context.Request.Cookies.TryGetValue(AccessTokenCookieName, out var cookieToken)
                            && !string.IsNullOrWhiteSpace(cookieToken))
                        {
                            context.Token = cookieToken;
                            return Task.CompletedTask;
                        }

                        var environment = context.HttpContext.RequestServices.GetRequiredService<IWebHostEnvironment>();
                        var allowBearer = environment.IsDevelopment()
                            || environment.IsEnvironment("Testing")
                            || configuration.GetValue("Auth:AllowBearerToken", false);

                        if (allowBearer)
                        {
                            var authHeader = context.Request.Headers.Authorization.FirstOrDefault();
                            if (!string.IsNullOrEmpty(authHeader)
                                && authHeader.StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase))
                            {
                                context.Token = authHeader["Bearer ".Length..].Trim();
                            }
                        }

                        return Task.CompletedTask;
                    },
                    OnChallenge = async context =>
                    {
                        context.HandleResponse();
                        await ApiResponse.Error("غير مصرح.", "UNAUTHORIZED_ACCESS", status: StatusCodes.Status401Unauthorized)
                            .ExecuteAsync(context.HttpContext);
                    },
                    OnForbidden = async context =>
                    {
                        await ApiResponse.Error("ليس لديك الصلاحية المطلوبة.", "FORBIDDEN_ACCESS", status: StatusCodes.Status403Forbidden)
                            .ExecuteAsync(context.HttpContext);
                    }
                };
            });

        services.AddAuthorization();
        return services;
    }

    public static void SetAuthCookies(this HttpResponse response, string accessToken, string refreshToken, IConfiguration configuration, IWebHostEnvironment environment)
    {
        var accessMinutes = configuration.GetValue("SessionSecurity:AccessTokenMinutes", 15);
        var refreshDays = configuration.GetValue("SessionSecurity:RefreshTokenDays", 30);
        var secure = environment.IsDevelopment() ? CookieSecurePolicy.SameAsRequest : CookieSecurePolicy.Always;

        response.Cookies.Append(AccessTokenCookieName, accessToken, new CookieOptions
        {
            HttpOnly = true,
            Secure = secure == CookieSecurePolicy.Always || !environment.IsDevelopment(),
            SameSite = SameSiteMode.Lax,
            Expires = DateTimeOffset.UtcNow.AddMinutes(accessMinutes),
            Path = "/"
        });

        response.Cookies.Append(RefreshTokenCookieName, refreshToken, new CookieOptions
        {
            HttpOnly = true,
            Secure = secure == CookieSecurePolicy.Always || !environment.IsDevelopment(),
            SameSite = SameSiteMode.Lax,
            Expires = DateTimeOffset.UtcNow.AddDays(refreshDays),
            Path = "/api/Auth"
        });

        // Double-submit CSRF cookie: must be readable by client-side JS so it can be echoed
        // back in the X-CSRF-TOKEN header; only meaningful for the cookie-based (web) auth flow.
        var csrfToken = Convert.ToBase64String(RandomNumberGenerator.GetBytes(32));
        response.Cookies.Append(CsrfCookieName, csrfToken, new CookieOptions
        {
            HttpOnly = false,
            Secure = secure == CookieSecurePolicy.Always || !environment.IsDevelopment(),
            SameSite = SameSiteMode.Lax,
            Expires = DateTimeOffset.UtcNow.AddMinutes(accessMinutes),
            Path = "/"
        });
    }

    public static void ClearAuthCookies(this HttpResponse response)
    {
        response.Cookies.Delete(AccessTokenCookieName, new CookieOptions { Path = "/" });
        response.Cookies.Delete(RefreshTokenCookieName, new CookieOptions { Path = "/api/Auth" });
        response.Cookies.Delete(CsrfCookieName, new CookieOptions { Path = "/" });
    }
}
