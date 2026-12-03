namespace Application.Common.Security;

public interface ICurrentUser
{
    string? UserId { get; }
    Guid? CenterId { get; }
    string? UserName { get; }
    bool IsAuthenticated { get; }
    bool IsServiceProvider { get; }
}
