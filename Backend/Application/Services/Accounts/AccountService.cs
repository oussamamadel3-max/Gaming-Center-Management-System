using Application.Common.Paging;
using Application.Common.Security;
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
    private readonly ILiveEventPublisher _live;

    public AccountService(IUnitOfWork unitOfWork, IUserAccountStore userAccounts, ILiveEventPublisher? live = null)
    {
        _unitOfWork = unitOfWork;
        _userAccounts = userAccounts;
        _live = live ?? NullLiveEventPublisher.Instance;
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

        var created = await RequireCustomerAsync(user.Id, cancellationToken);
        await _live.PublishAccountEventAsync("AccountStateChanged", created.UserId, created.CenterId, cancellationToken);
        return Map(created);
    }

    /// <inheritdoc />
    /// <inheritdoc />
    public async Task<PagedResult<AccountListItemDto>> ListAsync(PageRequest page, CancellationToken cancellationToken = default)
    {
        var (rows, total) = await _userAccounts.ListCustomersPageAsync(page.Skip, page.PageSize, cancellationToken);
        var items = rows.Select(row => new AccountListItemDto
        {
            UserId = row.UserId,
            UserName = row.UserName,
            Email = row.Email,
            SubscriptionEndUtc = row.SubscriptionEndUtc
        }).ToList();
        return PagedResult<AccountListItemDto>.Create(items, total, page);
    }

    /// <inheritdoc />
    public async Task<AccountDetailDto> GetAsync(string userId, CancellationToken cancellationToken = default)
        => Map(await RequireCustomerAsync(userId, cancellationToken));

    /// <inheritdoc />
    public async Task<AccountDetailDto> DisableAsync(string userId, DateTimeOffset? expectedUpdatedAt, CancellationToken cancellationToken = default)
    {
        var account = await RequireCustomerAsync(userId, cancellationToken);
        await ApplyActiveAsync(account, false, revokeSessions: true, expectedUpdatedAt, cancellationToken);
        await _live.PublishAccountEventAsync("AccountSuspended", account.UserId, account.CenterId, cancellationToken);
        return Map(await RequireCustomerAsync(userId, cancellationToken));
    }

    /// <inheritdoc />
    public async Task<AccountDetailDto> EnableAsync(string userId, DateTimeOffset? expectedUpdatedAt, CancellationToken cancellationToken = default)
    {
        var account = await RequireCustomerAsync(userId, cancellationToken);
        await ApplyActiveAsync(account, true, revokeSessions: false, expectedUpdatedAt, cancellationToken);
        await _live.PublishAccountEventAsync("AccountActivated", account.UserId, account.CenterId, cancellationToken);
        return Map(await RequireCustomerAsync(userId, cancellationToken));
    }

    /// <inheritdoc />
    public async Task<AccountDetailDto> SetSubscriptionAsync(
        string userId,
        SetSubscriptionRequest request,
        DateTimeOffset? expectedUpdatedAt,
        CancellationToken cancellationToken = default)
    {
        var account = await RequireCustomerAsync(userId, cancellationToken);
        if (request.SubscriptionEndUtc <= request.SubscriptionStartUtc)
            throw new BadRequestException("تاريخ نهاية الاشتراك يجب أن يكون بعد تاريخ البداية.");

        var affected = await _unitOfWork.Centers.SetSubscriptionWindowAsync(
            account.CenterId,
            request.SubscriptionStartUtc,
            request.SubscriptionEndUtc,
            expectedUpdatedAt,
            cancellationToken);

        if (affected == 0)
            await ThrowCenterConflictAsync(account.CenterId, userId, cancellationToken);

        await _live.PublishAccountEventAsync("SubscriptionRenewed", account.UserId, account.CenterId, cancellationToken);
        return Map(await RequireCustomerAsync(userId, cancellationToken));
    }

    private async Task ApplyActiveAsync(
        CustomerAccountRecord account,
        bool isActive,
        bool revokeSessions,
        DateTimeOffset? expectedUpdatedAt,
        CancellationToken cancellationToken)
    {
        var outcome = await _userAccounts.SetCustomerActiveAsync(
            account.UserId,
            account.CenterId,
            isActive,
            revokeSessions,
            expectedUpdatedAt,
            cancellationToken);

        if (outcome == CenterWriteOutcome.Updated)
            return;

        if (outcome == CenterWriteOutcome.Conflict)
            throw new ConflictException("تم تعديل الحساب من جهة أخرى. أعد التحميل ثم أعد المحاولة.", "CONCURRENCY_CONFLICT");

        throw new NotFoundException("الحساب", account.UserId);
    }

    private async Task ThrowCenterConflictAsync(Guid centerId, string userId, CancellationToken cancellationToken)
    {
        var center = await _unitOfWork.Centers.GetByIdAsync(centerId, cancellationToken);
        if (center is null)
            throw new NotFoundException("الحساب", userId);

        throw new ConflictException("تم تعديل الحساب من جهة أخرى. أعد التحميل ثم أعد المحاولة.", "CONCURRENCY_CONFLICT");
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
        IsActive = row.IsActive,
        UpdatedAt = row.UpdatedAt
    };
}
