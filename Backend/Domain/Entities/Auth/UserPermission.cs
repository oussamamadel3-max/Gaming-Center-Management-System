namespace Domain.Entities.Auth;

public class UserPermission
{
    public string UserId { get; set; } = string.Empty;
    public int PermissionId { get; set; }

    public User? User { get; set; }
    public Permission? Permission { get; set; }
}
