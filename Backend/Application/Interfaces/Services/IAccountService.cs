using Application.Dtos.Accounts;

namespace Application.Interfaces.Services;

/// <summary>
/// System-owner administration of customer accounts. Never returns operational rows.
/// </summary>
public interface IAccountService
{
    /// <summary>Creates a center-owner account with a null subscription window.</summary>
    Task<AccountDetailDto> CreateAsync(CreateAccountRequest request, CancellationToken cancellationToken = default);

    /// <summary>Lists customer accounts: username, email, and subscription end.</summary>
    Task<IReadOnlyList<AccountListItemDto>> ListAsync(CancellationToken cancellationToken = default);

    /// <summary>Account detail for one customer.</summary>
    Task<AccountDetailDto> GetAsync(string userId, CancellationToken cancellationToken = default);

    /// <summary>Disables the user and center and revokes refresh tokens.</summary>
    Task<AccountDetailDto> DisableAsync(string userId, CancellationToken cancellationToken = default);

    /// <summary>Re-enables the user and center without changing subscription dates.</summary>
    Task<AccountDetailDto> EnableAsync(string userId, CancellationToken cancellationToken = default);

    /// <summary>Sets the current subscription window. End must be after start.</summary>
    Task<AccountDetailDto> SetSubscriptionAsync(string userId, SetSubscriptionRequest request, CancellationToken cancellationToken = default);
}
