namespace Domain.Entities.Auth;

public class UserRoleAssociation
{
    public string UserId { get; set; } = string.Empty;
    public string RoleId { get; set; } = string.Empty;

    public User? User { get; set; }
    public Role? Role { get; set; }
}
