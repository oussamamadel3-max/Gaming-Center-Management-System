using Application.Common.Paging;
using Application.Dtos.Accounts;

namespace Application.Interfaces.Services;

/// <summary>
/// System-owner administration of customer accounts. Never returns operational rows.
/// </summary>
public interface IAccountService
{
    /// <summary>Creates a center-owner account with a null subscription window.</summary>
    Task<AccountDetailDto> CreateAsync(CreateAccountRequest request, CancellationToken cancellationToken = default);

    /// <summary>One page of customer accounts: username, email, and subscription end.</summary>
    Task<PagedResult<AccountListItemDto>> ListAsync(PageRequest page, CancellationToken cancellationToken = default);

    /// <summary>Account detail for one customer.</summary>
    Task<AccountDetailDto> GetAsync(string userId, CancellationToken cancellationToken = default);

    /// <summary>Disables the user and center and revokes refresh tokens when <paramref name="expectedUpdatedAt"/> still matches.</summary>
    Task<AccountDetailDto> DisableAsync(string userId, DateTimeOffset? expectedUpdatedAt, CancellationToken cancellationToken = default);

    /// <summary>Re-enables the user and center without changing subscription dates when <paramref name="expectedUpdatedAt"/> still matches.</summary>
    Task<AccountDetailDto> EnableAsync(string userId, DateTimeOffset? expectedUpdatedAt, CancellationToken cancellationToken = default);

    /// <summary>Sets the current subscription window when <paramref name="expectedUpdatedAt"/> still matches. End must be after start.</summary>
    Task<AccountDetailDto> SetSubscriptionAsync(string userId, SetSubscriptionRequest request, DateTimeOffset? expectedUpdatedAt, CancellationToken cancellationToken = default);
}
