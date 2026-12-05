using Application.Dtos.Accounts;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Entities.Gaming;
using Microsoft.EntityFrameworkCore;

namespace Application.Services.Accounts;

/// <summary>
/// Creates and administers customer accounts for the system owner.
/// The center name is the username. Subscription dates stay null until set explicitly.
/// </summary>
public class AccountService : IAccountService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IUserAccountStore _userAccounts;

    public AccountService(IUnitOfWork unitOfWork, IUserAccountStore userAccounts)
    {
        _unitOfWork = unitOfWork;
        _userAccounts = userAccounts;
    }

    /// <inheritdoc />
    public async Task<AccountDetailDto> CreateAsync(CreateAccountRequest request, CancellationToken cancellationToken = default)
    {
        var userName = request.UserName.Trim();
        var email = request.Email.Trim();

        if (await _userAccounts.FindByUserNameAsync(userName, cancellationToken) is not null)
            throw new ConflictException("اسم المستخدم مستخدم مسبقاً.");

        if (await _userAccounts.EmailInUseAsync(email, cancellationToken))
            throw new ConflictException("البريد الإلكتروني مستخدم مسبقاً.");

        if (await _unitOfWork.Centers.ExistsByNameAsync(userName, cancellationToken))
            throw new ConflictException("يوجد مركز بنفس الاسم.");

        var now = DateTimeOffset.UtcNow;
        var center = new Center
        {
            Id = Guid.NewGuid(),
            CenterName = userName,
            IsActive = true,
            CreatedAtUtc = now,
            CreatedAt = now,
            SubscriptionStartUtc = null,
            SubscriptionEndUtc = null
        };

        _unitOfWork.Centers.Add(center);
        try
        {
            await _unitOfWork.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException)
        {
            throw new ConflictException("يوجد مركز بنفس الاسم.");
        }

        var (succeeded, user, errors) = await _userAccounts.CreateOwnerAsync(
            userName,
            request.Password,
            userName,
            email,
            center.Id,
            cancellationToken);

        if (!succeeded || user is null)
        {
            _unitOfWork.Centers.Remove(center);
            await _unitOfWork.SaveChangesAsync(cancellationToken);
            throw new BadRequestException(errors.Count > 0
                ? string.Join(" ", errors)
                : "تعذر إنشاء الحساب.");
        }

        return Map(await RequireCustomerAsync(user.Id, cancellationToken));
    }

    /// <inheritdoc />
    public async Task<IReadOnlyList<AccountListItemDto>> ListAsync(CancellationToken cancellationToken = default)
    {
        var rows = await _userAccounts.ListCustomersAsync(cancellationToken);
        return rows.Select(row => new AccountListItemDto
        {
            UserId = row.UserId,
            UserName = row.UserName,
            Email = row.Email,
            SubscriptionEndUtc = row.SubscriptionEndUtc
        }).ToList();
    }

    /// <inheritdoc />
    public async Task<AccountDetailDto> GetAsync(string userId, CancellationToken cancellationToken = default)
        => Map(await RequireCustomerAsync(userId, cancellationToken));

    /// <inheritdoc />
    public async Task<AccountDetailDto> DisableAsync(string userId, CancellationToken cancellationToken = default)
    {
        var account = await RequireCustomerAsync(userId, cancellationToken);
        var updated = await _userAccounts.SetCustomerActiveAsync(account.UserId, account.CenterId, false, revokeSessions: true, cancellationToken);
        if (!updated)
            throw new ConflictException("تعذر تعطيل الحساب.");

        return Map(await RequireCustomerAsync(userId, cancellationToken));
    }

    /// <inheritdoc />
    public async Task<AccountDetailDto> EnableAsync(string userId, CancellationToken cancellationToken = default)
    {
        var account = await RequireCustomerAsync(userId, cancellationToken);
        var updated = await _userAccounts.SetCustomerActiveAsync(account.UserId, account.CenterId, true, revokeSessions: false, cancellationToken);
        if (!updated)
            throw new ConflictException("تعذر تفعيل الحساب.");

        return Map(await RequireCustomerAsync(userId, cancellationToken));
    }

    /// <inheritdoc />
    public async Task<AccountDetailDto> SetSubscriptionAsync(string userId, SetSubscriptionRequest request, CancellationToken cancellationToken = default)
    {
        var account = await RequireCustomerAsync(userId, cancellationToken);
        if (request.SubscriptionEndUtc <= request.SubscriptionStartUtc)
            throw new BadRequestException("تاريخ نهاية الاشتراك يجب أن يكون بعد تاريخ البداية.");

        var affected = await _unitOfWork.Centers.SetSubscriptionWindowAsync(
            account.CenterId,
            request.SubscriptionStartUtc,
            request.SubscriptionEndUtc,
            cancellationToken);

        if (affected == 0)
            throw new NotFoundException("الحساب", userId);

        return Map(await RequireCustomerAsync(userId, cancellationToken));
    }

    private async Task<CustomerAccountRecord> RequireCustomerAsync(string userId, CancellationToken cancellationToken)
        => await _userAccounts.FindCustomerAsync(userId, cancellationToken)
           ?? throw new NotFoundException("الحساب", userId);

    private static AccountDetailDto Map(CustomerAccountRecord row) => new()
    {
        UserId = row.UserId,
        UserName = row.UserName,
        Email = row.Email,
        CreatedAtUtc = row.CreatedAtUtc,
        SubscriptionStartUtc = row.SubscriptionStartUtc,
        SubscriptionEndUtc = row.SubscriptionEndUtc,
        IsActive = row.IsActive
    };
}
