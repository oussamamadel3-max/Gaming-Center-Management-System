using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Application.Common.Permissions;
using Application.Interfaces.Services;
using Application.Options;
using Domain.Entities.Auth;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;

namespace Infrastructure.Identity.Services;

public class TokenService : ITokenService
{
    private readonly IUserAccountStore _userAccounts;
    private readonly JwtOptions _jwtOptions;
    private readonly SessionSecurityOptions _sessionOptions;

    public TokenService(
        IUserAccountStore userAccounts,
        IOptions<JwtOptions> jwtOptions,
        IOptions<SessionSecurityOptions> sessionOptions)
    {
        _userAccounts = userAccounts;
        _jwtOptions = jwtOptions.Value;
        _sessionOptions = sessionOptions.Value;
    }

    public async Task<(string AccessToken, DateTimeOffset ExpiresAtUtc)> CreateAccessTokenAsync(
        User user,
        string sessionId,
        CancellationToken cancellationToken = default)
    {
        var permissions = await _userAccounts.GetPermissionsAsync(user, cancellationToken);
        var isServiceProvider = await _userAccounts.IsInRoleAsync(user, "ServiceProvider", cancellationToken)
            || permissions.Contains(SystemPermissions.ServiceProvider.ManageCenters);

        var expiresAt = DateTimeOffset.UtcNow.AddMinutes(
            _sessionOptions.AccessTokenMinutes > 0
                ? _sessionOptions.AccessTokenMinutes
                : _jwtOptions.AccessTokenMinutes);

        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, user.Id),
            new(ClaimTypes.NameIdentifier, user.Id),
            new("userId", user.Id),
            new(JwtRegisteredClaimNames.UniqueName, user.UserName ?? string.Empty),
            new(ClaimTypes.Name, user.UserName ?? string.Empty),
            new("session_id", sessionId),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString("N"))
        };

        if (user.CenterId.HasValue)
            claims.Add(new Claim("center_id", user.CenterId.Value.ToString("D")));

        foreach (var permission in permissions)
            claims.Add(new Claim("permissions", permission));

        if (isServiceProvider)
        {
            claims.Add(new Claim("role", "ServiceProvider"));
            claims.Add(new Claim(ClaimTypes.Role, "ServiceProvider"));
            claims.Add(new Claim("is_service_provider", "true"));
        }
        else if (await _userAccounts.IsInRoleAsync(user, "CenterOwner", cancellationToken))
        {
            claims.Add(new Claim("role", "CenterOwner"));
            claims.Add(new Claim(ClaimTypes.Role, "CenterOwner"));
        }

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtOptions.SigningKey));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
        var token = new JwtSecurityToken(
            issuer: _jwtOptions.Issuer,
            audience: _jwtOptions.Audience,
            claims: claims,
            notBefore: DateTime.UtcNow,
            expires: expiresAt.UtcDateTime,
            signingCredentials: credentials);

        return (new JwtSecurityTokenHandler().WriteToken(token), expiresAt);
    }

    public string GenerateRefreshToken()
    {
        var bytes = RandomNumberGenerator.GetBytes(64);
        return Convert.ToBase64String(bytes);
    }

    public string HashToken(string token)
    {
        var hash = SHA256.HashData(Encoding.UTF8.GetBytes(token));
        return Convert.ToHexString(hash).ToLowerInvariant();
    }
}
