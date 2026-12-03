using Domain.Common;
using Domain.Interfaces;
using Microsoft.AspNetCore.Identity;

namespace Domain.Entities.Auth;

public class User : IdentityUser, IAuditableEntity
{
    public Guid? CenterId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public bool IsActive { get; set; } = true;
    public int LoginLockoutTier { get; set; }
    public DateTimeOffset CreationDate { get; set; } = DateTimeOffset.UtcNow;

    public ICollection<UserRoleAssociation> UserRoles { get; set; } = new List<UserRoleAssociation>();
    public ICollection<UserPermission> UserPermissions { get; set; } = new List<UserPermission>();
    public ICollection<UserRefreshToken> RefreshTokens { get; set; } = new List<UserRefreshToken>();
    public ICollection<AuthenticationSession> AuthenticationSessions { get; set; } = new List<AuthenticationSession>();

    public long GetPrimaryKey() => AuditPrimaryKey.FromString(Id);

    public Guid? GetPrimaryGuid() => Guid.TryParse(Id, out var g) ? g : null;
}
