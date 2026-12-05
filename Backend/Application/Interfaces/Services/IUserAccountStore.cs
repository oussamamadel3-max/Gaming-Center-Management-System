using Application.Dtos.Accounts;
using Application.Common.Security;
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

    /// <summary>True when another user already has this email.</summary>
    Task<bool> EmailInUseAsync(string email, CancellationToken cancellationToken = default);

    /// <summary>Center-owner accounts only. No devices, sessions, or money.</summary>
    Task<IReadOnlyList<CustomerAccountRecord>> ListCustomersAsync(CancellationToken cancellationToken = default);

    /// <summary>One page of center-owner accounts, newest first. The count is every customer.</summary>
    Task<(IReadOnlyList<CustomerAccountRecord> Items, int TotalCount)> ListCustomersPageAsync(int skip, int take, CancellationToken cancellationToken = default);

    /// <summary>One center-owner account, or null when the id is not a customer.</summary>
    Task<CustomerAccountRecord?> FindCustomerAsync(string userId, CancellationToken cancellationToken = default);

    /// <summary>
    /// Sets <c>IsActive</c> on the user and the center together when <paramref name="expectedUpdatedAt"/> matches <c>Center.UpdatedAt</c>.
    /// When <paramref name="revokeSessions"/> is true, refresh tokens and sessions are revoked in the same transaction.
    /// Subscription dates are not modified.
    /// </summary>
    Task<CenterWriteOutcome> SetCustomerActiveAsync(
        string userId,
        Guid centerId,
        bool isActive,
        bool revokeSessions,
        DateTimeOffset? expectedUpdatedAt,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Verifies the current password and replaces it. A wrong current password leaves the stored hash unchanged.
    /// </summary>
    Task<(bool Succeeded, IReadOnlyList<string> Errors)> ChangePasswordAsync(
        User user,
        string currentPassword,
        string newPassword,
        CancellationToken cancellationToken = default);
}
