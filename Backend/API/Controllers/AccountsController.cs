using API.Attributes;
using API.Infrastructure;
using API.Live;
using Application.Common.Paging;
using Application.Common.Permissions;
using Application.Dtos.Accounts;
using Application.Interfaces.Services;
using Application.Services.Idempotency;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace API.Controllers;

/// <summary>
/// Customer-account administration for the system owner. No operational data is returned.
/// </summary>
[Authorize]
[AuthorizePermission(SystemPermissions.Accounts.Manage)]
[Route("api/[controller]")]
[ApiController]
public class AccountsController : ControllerBase
{
    private readonly IAccountService _accounts;
    private readonly IIdempotentCreate _idempotent;
    private readonly LiveRequestContext _live;

    public AccountsController(IAccountService accounts, IIdempotentCreate idempotent, LiveRequestContext live)
    {
        _accounts = accounts;
        _idempotent = idempotent;
        _live = live;
    }

    /// <summary>Creates a customer account. Subscription dates stay empty.</summary>
    [HttpPost]
    public async Task<IResult> Create([FromBody] CreateAccountRequest request, CancellationToken cancellationToken)
    {
        var outcome = await _idempotent.ExecuteForSystemOwnerAsync(
            _live.IdempotencyKey,
            request,
            "account",
            async () =>
            {
                var data = await _accounts.CreateAsync(request, cancellationToken);
                return (data.UserId, data);
            },
            cancellationToken);

        return ApiResponse.Success("تم إنشاء الحساب.", outcome.Value, StatusCodes.Status201Created);
    }

    /// <summary>Returns one page of customer accounts.</summary>
    [HttpGet]
    public async Task<IResult> List([FromQuery] int? page, [FromQuery] int? pageSize, CancellationToken cancellationToken)
    {
        var data = await _accounts.ListAsync(PageRequest.Normalize(page, pageSize), cancellationToken);
        return ApiResponse.Success("تم جلب الحسابات.", data);
    }

    /// <summary>Returns one customer account.</summary>
    [HttpGet("{userId}")]
    public async Task<IResult> Get(string userId, CancellationToken cancellationToken)
    {
        var data = await _accounts.GetAsync(userId, cancellationToken);
        return ApiResponse.Success("تم جلب الحساب.", data);
    }

    /// <summary>Disables the customer and revokes refresh tokens.</summary>
    [HttpPost("{userId}/disable")]
    public async Task<IResult> Disable(string userId, CancellationToken cancellationToken)
    {
        var data = await _accounts.DisableAsync(userId, _live.ReadIfMatch(), cancellationToken);
        return ApiResponse.Success("تم تعطيل الحساب.", data);
    }

    /// <summary>Enables the customer without changing the subscription window.</summary>
    [HttpPost("{userId}/enable")]
    public async Task<IResult> Enable(string userId, CancellationToken cancellationToken)
    {
        var data = await _accounts.EnableAsync(userId, _live.ReadIfMatch(), cancellationToken);
        return ApiResponse.Success("تم تفعيل الحساب.", data);
    }

    /// <summary>Sets the current subscription window.</summary>
    [HttpPut("{userId}/subscription")]
    public async Task<IResult> SetSubscription(string userId, [FromBody] SetSubscriptionRequest request, CancellationToken cancellationToken)
    {
        var data = await _accounts.SetSubscriptionAsync(userId, request, _live.ReadIfMatch(), cancellationToken);
        return ApiResponse.Success("تم تحديث الاشتراك.", data);
    }
}
