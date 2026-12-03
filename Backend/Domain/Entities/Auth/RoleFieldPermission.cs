using Domain.Enums;

namespace Domain.Entities.Auth;

public class RoleFieldPermission
{
    public string RoleId { get; set; } = string.Empty;
    public int FieldPermissionId { get; set; }
    public FieldAccessType Access { get; set; } = FieldAccessType.None;

    public Role? Role { get; set; }
    public FieldPermission? FieldPermission { get; set; }
}
