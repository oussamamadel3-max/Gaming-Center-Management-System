using Domain.Enums;

namespace Domain.Entities.Auth;

public class UserFieldPermission
{
    public string UserId { get; set; } = string.Empty;
    public int FieldPermissionId { get; set; }
    public FieldAccessType Access { get; set; } = FieldAccessType.None;

    public User? User { get; set; }
    public FieldPermission? FieldPermission { get; set; }
}
