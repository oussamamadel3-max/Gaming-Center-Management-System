namespace Application.Dtos.Auth;

public class AuthUserDto
{
    public string Id { get; set; } = string.Empty;
    public string UserName { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public Guid? CenterId { get; set; }
    public bool IsServiceProvider { get; set; }
    public IReadOnlyList<string> Permissions { get; set; } = Array.Empty<string>();
}
