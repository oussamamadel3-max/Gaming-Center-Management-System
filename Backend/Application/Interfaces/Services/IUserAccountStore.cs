using Domain.Entities.Auth;

namespace Application.Interfaces.Services;

/// <summary>
/// Identity-facing account operations implemented in Infrastructure.
/// </summary>
public interface IUserAccountStore
{
    Task<User?> FindByUserNameAsync(string userName, CancellationToken cancellationToken = default);
    Task<User?> FindByIdAsync(string userId, CancellationToken cancellationToken = default);
    Task<bool> CheckPasswordAsync(User user, string password, CancellationToken cancellationToken = default);
    Task<(bool Succeeded, User? User, IReadOnlyList<string> Errors)> CreateOwnerAsync(
        string userName,
        string password,
        string fullName,
        string? email,
        Guid centerId,
        CancellationToken cancellationToken = default);
    Task<IReadOnlyList<string>> GetPermissionsAsync(User user, CancellationToken cancellationToken = default);
    Task<bool> IsInRoleAsync(User user, string roleName, CancellationToken cancellationToken = default);
    Task AddRefreshTokenAsync(UserRefreshToken token, CancellationToken cancellationToken = default);
    Task<UserRefreshToken?> FindRefreshTokenByHashAsync(string tokenHash, CancellationToken cancellationToken = default);
    Task RevokeRefreshTokenAsync(UserRefreshToken token, string? replacedByHash, CancellationToken cancellationToken = default);
    Task AddAuthenticationSessionAsync(AuthenticationSession session, CancellationToken cancellationToken = default);
    Task RevokeAuthenticationSessionsAsync(string userId, CancellationToken cancellationToken = default);
}
