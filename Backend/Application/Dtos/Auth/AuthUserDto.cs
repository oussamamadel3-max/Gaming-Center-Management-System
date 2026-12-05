namespace Application.Dtos.Auth;

public class AuthUserDto
{
    public string Id { get; set; } = string.Empty;
    public string UserName { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public Guid? CenterId { get; set; }
    public bool IsServiceProvider { get; set; }
    public IReadOnlyList<string> Permissions { get; set; } = Array.Empty<string>();

    /// <summary>Account creation time (<c>User.CreationDate</c>), not a client-supplied value.</summary>
    public DateTimeOffset CreatedAtUtc { get; set; }

    /// <summary>Current subscription start. Null until the system owner sets it.</summary>
    public DateTimeOffset? SubscriptionStartUtc { get; set; }

    /// <summary>Current subscription end (exclusive). Null until the system owner sets it.</summary>
    public DateTimeOffset? SubscriptionEndUtc { get; set; }

    /// <summary>
    /// True when UtcNow is inside [SubscriptionStartUtc, SubscriptionEndUtc).
    /// False for the system owner and for a customer with no or a closed window.
    /// </summary>
    public bool SubscriptionActive { get; set; }
}
