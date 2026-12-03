using Domain.Entities.Auth;

namespace Application.Interfaces.Services;

public interface ITokenService
{
    Task<(string AccessToken, DateTimeOffset ExpiresAtUtc)> CreateAccessTokenAsync(User user, string sessionId, CancellationToken cancellationToken = default);
    string GenerateRefreshToken();
    string HashToken(string token);
}
