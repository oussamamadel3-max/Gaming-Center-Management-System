using Application.Common.Security;
using Application.Dtos.Accounts;
using Application.Interfaces.Services;
using Domain.Entities.Auth;
using Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace Infrastructure.Identity.Services;

public class UserAccountStore : IUserAccountStore
{
    public const string CenterOwnerRole = "CenterOwner";
    public const string ServiceProviderRole = "ServiceProvider";

    private readonly UserManager<User> _userManager;
    private readonly RoleManager<Role> _roleManager;
    private readonly AppDbContext _db;

    public UserAccountStore(
        UserManager<User> userManager,
        RoleManager<Role> roleManager,
        AppDbContext db)
    {
        _userManager = userManager;
        _roleManager = roleManager;
        _db = db;
    }

    public Task<User?> FindByUserNameAsync(string userName, CancellationToken cancellationToken = default)
        => _userManager.Users.FirstOrDefaultAsync(u => u.UserName == userName, cancellationToken);

    public Task<User?> FindByIdAsync(string userId, CancellationToken cancellationToken = default)
        => _userManager.Users.FirstOrDefaultAsync(u => u.Id == userId, cancellationToken);

    public async Task<bool> CheckPasswordAsync(User user, string password, CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();
        return await _userManager.CheckPasswordAsync(user, password);
    }

    public async Task<(bool Succeeded, User? User, IReadOnlyList<string> Errors)> CreateOwnerAsync(
        string userName,
        string password,
        string fullName,
        string? email,
        Guid centerId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        var user = new User
        {
            UserName = userName,
            Email = email,
            FullName = fullName,
            CenterId = centerId,
            IsActive = true,
            CreationDate = DateTimeOffset.UtcNow,
            EmailConfirmed = !string.IsNullOrWhiteSpace(email)
        };

        var createResult = await _userManager.CreateAsync(user, password);
        if (!createResult.Succeeded)
            return (false, null, createResult.Errors.Select(e => e.Description).ToList());

        if (!await _roleManager.RoleExistsAsync(CenterOwnerRole))
        {
            await _roleManager.CreateAsync(new Role
            {
                Name = CenterOwnerRole,
                NormalizedName = CenterOwnerRole.ToUpperInvariant(),
                Description = "Center owner",
                IsSystemRole = true,
                IsActive = true
            });
        }

        var roleResult = await _userManager.AddToRoleAsync(user, CenterOwnerRole);
        if (!roleResult.Succeeded)
        {
            await _userManager.DeleteAsync(user);
            return (false, null, roleResult.Errors.Select(e => e.Description).ToList());
        }

        var role = await _roleManager.FindByNameAsync(CenterOwnerRole);
        if (role is not null)
        {
            _db.UserRoleAssociations.Add(new UserRoleAssociation
            {
                UserId = user.Id,
                RoleId = role.Id
            });
            await _db.SaveChangesAsync(cancellationToken);
        }

        return (true, user, Array.Empty<string>());
    }

    public async Task<IReadOnlyList<string>> GetPermissionsAsync(User user, CancellationToken cancellationToken = default)
    {
        var roleNames = await _userManager.GetRolesAsync(user);
        var roleIds = await _db.Roles.AsNoTracking()
            .Where(r => roleNames.Contains(r.Name!))
            .Select(r => r.Id)
            .ToListAsync(cancellationToken);

        var rolePermissions = await _db.RolePermissions.AsNoTracking()
            .Where(rp => roleIds.Contains(rp.RoleId))
            .Join(_db.Permissions.AsNoTracking().Where(p => p.IsActive),
                rp => rp.PermissionId,
                p => p.Id,
                (_, p) => p.Name)
            .ToListAsync(cancellationToken);

        var direct = await _db.UserPermissions.AsNoTracking()
            .Where(up => up.UserId == user.Id)
            .Join(_db.Permissions.AsNoTracking().Where(p => p.IsActive),
                up => up.PermissionId,
                p => p.Id,
                (_, p) => p.Name)
            .ToListAsync(cancellationToken);

        return rolePermissions.Concat(direct)
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList();
    }

    public async Task<bool> IsInRoleAsync(User user, string roleName, CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();
        return await _userManager.IsInRoleAsync(user, roleName);
    }

    public async Task AddRefreshTokenAsync(UserRefreshToken token, CancellationToken cancellationToken = default)
    {
        _db.UserRefreshTokens.Add(token);
        await _db.SaveChangesAsync(cancellationToken);
    }

    public Task<UserRefreshToken?> FindRefreshTokenByHashAsync(string tokenHash, CancellationToken cancellationToken = default)
        => _db.UserRefreshTokens.FirstOrDefaultAsync(t => t.TokenHash == tokenHash, cancellationToken);

    public async Task RevokeRefreshTokenAsync(
        UserRefreshToken token,
        string? replacedByHash,
        CancellationToken cancellationToken = default)
    {
        token.IsRevoked = true;
        token.RevokedAtUtc = DateTimeOffset.UtcNow;
        token.ReplacedByTokenHash = replacedByHash;
        _db.UserRefreshTokens.Update(token);
        await _db.SaveChangesAsync(cancellationToken);
    }

    public async Task AddAuthenticationSessionAsync(AuthenticationSession session, CancellationToken cancellationToken = default)
    {
        _db.AuthenticationSessions.Add(session);
        await _db.SaveChangesAsync(cancellationToken);
    }

    public async Task RevokeAuthenticationSessionsAsync(string userId, CancellationToken cancellationToken = default)
    {
        var sessions = await _db.AuthenticationSessions
            .Where(s => s.UserId == userId && s.RevokedAtUtc == null)
            .ToListAsync(cancellationToken);

        var now = DateTimeOffset.UtcNow;
        foreach (var session in sessions)
            session.RevokedAtUtc = now;

        var tokens = await _db.UserRefreshTokens
            .Where(t => t.UserId == userId && !t.IsRevoked)
            .ToListAsync(cancellationToken);

        foreach (var token in tokens)
        {
            token.IsRevoked = true;
            token.RevokedAtUtc = now;
        }

        await _db.SaveChangesAsync(cancellationToken);
    }

    /// <inheritdoc />
    public Task<bool> EmailInUseAsync(string email, CancellationToken cancellationToken = default)
    {
        var normalized = email.Trim().ToUpperInvariant();
        return _db.Users.AsNoTracking().AnyAsync(u => u.NormalizedEmail == normalized, cancellationToken);
    }

    /// <inheritdoc />
    public async Task<IReadOnlyList<CustomerAccountRecord>> ListCustomersAsync(CancellationToken cancellationToken = default)
    {
        var role = await _roleManager.FindByNameAsync(CenterOwnerRole);
        if (role is null)
            return Array.Empty<CustomerAccountRecord>();

        return await CustomerQuery(role.Id)
            .OrderByDescending(row => row.CreatedAtUtc)
            .ToListAsync(cancellationToken);
    }

    /// <inheritdoc />
    public async Task<(IReadOnlyList<CustomerAccountRecord> Items, int TotalCount)> ListCustomersPageAsync(
        int skip,
        int take,
        CancellationToken cancellationToken = default)
    {
        var role = await _roleManager.FindByNameAsync(CenterOwnerRole);
        if (role is null)
            return ([], 0);

        var query = CustomerQuery(role.Id);
        var total = await query.CountAsync(cancellationToken);
        var items = await query
            .OrderByDescending(row => row.CreatedAtUtc)
            .ThenBy(row => row.UserId)
            .Skip(skip)
            .Take(take)
            .ToListAsync(cancellationToken);
        return (items, total);
    }

    /// <inheritdoc />
    public async Task<CustomerAccountRecord?> FindCustomerAsync(string userId, CancellationToken cancellationToken = default)
    {
        var role = await _roleManager.FindByNameAsync(CenterOwnerRole);
        if (role is null)
            return null;

        return await CustomerQuery(role.Id)
            .FirstOrDefaultAsync(row => row.UserId == userId, cancellationToken);
    }

    /// <inheritdoc />
    public async Task<CenterWriteOutcome> SetCustomerActiveAsync(
        string userId,
        Guid centerId,
        bool isActive,
        bool revokeSessions,
        DateTimeOffset? expectedUpdatedAt,
        CancellationToken cancellationToken = default)
    {
        await using var tx = await _db.Database.BeginTransactionAsync(cancellationToken);

        var centerRows = await _db.Centers
            .Where(c => c.Id == centerId && c.UpdatedAt == expectedUpdatedAt)
            .ExecuteUpdateAsync(setters => setters
                .SetProperty(c => c.IsActive, isActive)
                .SetProperty(c => c.UpdatedAt, DateTimeOffset.UtcNow), cancellationToken);

        if (centerRows != 1)
        {
            await tx.RollbackAsync(cancellationToken);
            var exists = await _db.Centers.AsNoTracking().AnyAsync(c => c.Id == centerId, cancellationToken);
            return exists ? CenterWriteOutcome.Conflict : CenterWriteOutcome.Missing;
        }

        var userRows = await _db.Users
            .Where(u => u.Id == userId && u.CenterId == centerId)
            .ExecuteUpdateAsync(setters => setters.SetProperty(u => u.IsActive, isActive), cancellationToken);

        if (userRows != 1)
        {
            await tx.RollbackAsync(cancellationToken);
            return CenterWriteOutcome.Missing;
        }

        if (revokeSessions)
        {
            var now = DateTimeOffset.UtcNow;
            await _db.AuthenticationSessions
                .Where(s => s.UserId == userId && s.RevokedAtUtc == null)
                .ExecuteUpdateAsync(setters => setters.SetProperty(s => s.RevokedAtUtc, now), cancellationToken);

            await _db.UserRefreshTokens
                .Where(t => t.UserId == userId && !t.IsRevoked)
                .ExecuteUpdateAsync(setters => setters
                    .SetProperty(t => t.IsRevoked, true)
                    .SetProperty(t => t.RevokedAtUtc, now), cancellationToken);
        }

        await tx.CommitAsync(cancellationToken);
        return CenterWriteOutcome.Updated;
    }

    /// <inheritdoc />
    public async Task<(bool Succeeded, IReadOnlyList<string> Errors)> ChangePasswordAsync(
        User user,
        string currentPassword,
        string newPassword,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();
        var result = await _userManager.ChangePasswordAsync(user, currentPassword, newPassword);
        if (result.Succeeded)
            return (true, Array.Empty<string>());

        return (false, result.Errors.Select(e => e.Description).ToList());
    }

    private IQueryable<CustomerAccountRecord> CustomerQuery(string roleId)
        => from link in _db.UserRoleAssociations.AsNoTracking()
           join user in _db.Users.AsNoTracking() on link.UserId equals user.Id
           join center in _db.Centers.AsNoTracking() on user.CenterId equals center.Id
           where link.RoleId == roleId
           select new CustomerAccountRecord
           {
               UserId = user.Id,
               UserName = user.UserName ?? string.Empty,
               Email = user.Email ?? string.Empty,
               CreatedAtUtc = user.CreationDate,
               IsActive = user.IsActive && center.IsActive,
               CenterId = center.Id,
               SubscriptionStartUtc = center.SubscriptionStartUtc,
               SubscriptionEndUtc = center.SubscriptionEndUtc,
               UpdatedAt = center.UpdatedAt
           };
}
