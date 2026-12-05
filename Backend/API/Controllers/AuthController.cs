using API.Extensions;
using API.Infrastructure;
using Application.Dtos.Auth;
using Application.Interfaces.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace API.Controllers;

[Route("api/[controller]")]
[ApiController]
public class AuthController : ControllerBase
{
    private readonly IAuthService _authService;
    private readonly IConfiguration _configuration;
    private readonly IWebHostEnvironment _environment;

    public AuthController(
        IAuthService authService,
        IConfiguration configuration,
        IWebHostEnvironment environment)
    {
        _authService = authService;
        _configuration = configuration;
        _environment = environment;
    }

    [AllowAnonymous]
    [EnableRateLimiting("auth")]
    [HttpPost("login")]
    public async Task<IResult> Login([FromBody] LoginRequest request, CancellationToken cancellationToken)
    {
        var result = await _authService.LoginAsync(request, cancellationToken);
        Response.SetAuthCookies(result.AccessToken, result.RefreshToken, _configuration, _environment);
        return ApiResponse.Success("تم تسجيل الدخول بنجاح.", result);
    }

    [AllowAnonymous]
    [EnableRateLimiting("auth")]
    [HttpPost("refresh")]
    public async Task<IResult> Refresh([FromBody] RefreshRequest? request, CancellationToken cancellationToken)
    {
        var refreshToken = request?.RefreshToken;
        if (string.IsNullOrWhiteSpace(refreshToken)
            && Request.Cookies.TryGetValue(JwtAuthenticationExtensions.RefreshTokenCookieName, out var cookieToken))
        {
            refreshToken = cookieToken;
        }

        var result = await _authService.RefreshAsync(new RefreshRequest { RefreshToken = refreshToken ?? string.Empty }, cancellationToken);
        Response.SetAuthCookies(result.AccessToken, result.RefreshToken, _configuration, _environment);
        return ApiResponse.Success("تم تحديث الجلسة بنجاح.", result);
    }

    [Authorize]
    [HttpPost("logout")]
    public async Task<IResult> Logout(CancellationToken cancellationToken)
    {
        await _authService.LogoutAsync(cancellationToken);
        Response.ClearAuthCookies();
        return ApiResponse.Success("تم تسجيل الخروج بنجاح.");
    }

    [Authorize]
    [HttpGet("me")]
    public async Task<IResult> Me(CancellationToken cancellationToken)
    {
        var me = await _authService.GetCurrentUserAsync(cancellationToken);
        return ApiResponse.Success("تم جلب بيانات المستخدم.", me);
    }

    /// <summary>
    /// Center-owner password change. Does not require an active subscription.
    /// </summary>
    [Authorize]
    [EnableRateLimiting("auth")]
    [HttpPost("change-password")]
    public async Task<IResult> ChangePassword([FromBody] ChangePasswordRequest request, CancellationToken cancellationToken)
    {
        await _authService.ChangePasswordAsync(request, cancellationToken);
        return ApiResponse.Success("تم تغيير كلمة المرور.");
    }
}
