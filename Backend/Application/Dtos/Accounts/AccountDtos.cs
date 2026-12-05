namespace Application.Dtos.Accounts;

/// <summary>
/// Customer account row used by the system-owner API. Contains no operational data.
/// </summary>
public sealed class CustomerAccountRecord
{
    public string UserId { get; init; } = string.Empty;
    public string UserName { get; init; } = string.Empty;
    public string Email { get; init; } = string.Empty;
    public DateTimeOffset CreatedAtUtc { get; init; }
    public bool IsActive { get; init; }
    public Guid CenterId { get; init; }
    public DateTimeOffset? SubscriptionStartUtc { get; init; }
    public DateTimeOffset? SubscriptionEndUtc { get; init; }

    /// <summary>Center row version. Null until the first administrative update.</summary>
    public DateTimeOffset? UpdatedAt { get; init; }
}

public sealed class CreateAccountRequest
{
    public string UserName { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
}

public sealed class SetSubscriptionRequest
{
    public DateTimeOffset SubscriptionStartUtc { get; set; }
    public DateTimeOffset SubscriptionEndUtc { get; set; }
}

public sealed class AccountListItemDto
{
    public string UserId { get; set; } = string.Empty;
    public string UserName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public DateTimeOffset? SubscriptionEndUtc { get; set; }
}

public sealed class AccountDetailDto
{
    public string UserId { get; set; } = string.Empty;
    public string UserName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public DateTimeOffset CreatedAtUtc { get; set; }
    public DateTimeOffset? SubscriptionStartUtc { get; set; }
    public DateTimeOffset? SubscriptionEndUtc { get; set; }
    public bool IsActive { get; set; }

    /// <summary>Value the client must send back in <c>If-Match</c>. Null when the center has not been updated.</summary>
    public DateTimeOffset? UpdatedAt { get; set; }
}
