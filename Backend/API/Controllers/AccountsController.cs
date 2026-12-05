using API.Attributes;
using API.Infrastructure;
using Application.Common.Permissions;
using Application.Dtos.Accounts;
using Application.Interfaces.Services;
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

    public AccountsController(IAccountService accounts)
    {
        _accounts = accounts;
    }

    /// <summary>Creates a customer account. Subscription dates stay empty.</summary>
    [HttpPost]
    public async Task<IResult> Create([FromBody] CreateAccountRequest request, CancellationToken cancellationToken)
    {
        var data = await _accounts.CreateAsync(request, cancellationToken);
        return ApiResponse.Success("تم إنشاء الحساب.", data, StatusCodes.Status201Created);
    }

    /// <summary>Lists customer accounts.</summary>
    [HttpGet]
    public async Task<IResult> List(CancellationToken cancellationToken)
    {
        var data = await _accounts.ListAsync(cancellationToken);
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
        var data = await _accounts.DisableAsync(userId, cancellationToken);
        return ApiResponse.Success("تم تعطيل الحساب.", data);
    }

    /// <summary>Enables the customer without changing the subscription window.</summary>
    [HttpPost("{userId}/enable")]
    public async Task<IResult> Enable(string userId, CancellationToken cancellationToken)
    {
        var data = await _accounts.EnableAsync(userId, cancellationToken);
        return ApiResponse.Success("تم تفعيل الحساب.", data);
    }

    /// <summary>Sets the current subscription window.</summary>
    [HttpPut("{userId}/subscription")]
    public async Task<IResult> SetSubscription(string userId, [FromBody] SetSubscriptionRequest request, CancellationToken cancellationToken)
    {
        var data = await _accounts.SetSubscriptionAsync(userId, request, cancellationToken);
        return ApiResponse.Success("تم تحديث الاشتراك.", data);
    }
}
