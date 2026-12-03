using Microsoft.AspNetCore.Identity;

namespace Domain.Entities.Auth;

public class Role : IdentityRole
{
    public string? Description { get; set; }
    public bool IsActive { get; set; } = true;
    public bool IsSystemRole { get; set; }

    public ICollection<RolePermission> RolePermissions { get; set; } = new List<RolePermission>();
    public ICollection<UserRoleAssociation> UserRoles { get; set; } = new List<UserRoleAssociation>();
}
