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
}
