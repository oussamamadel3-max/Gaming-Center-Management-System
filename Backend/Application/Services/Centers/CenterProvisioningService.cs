using Application.Common.Security;
using Application.Dtos.Centers;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Entities.Gaming;

namespace Application.Services.Centers;

public class CenterProvisioningService : ICenterProvisioningService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IUserAccountStore _userAccounts;
    private readonly ICurrentUser _currentUser;

    public CenterProvisioningService(
        IUnitOfWork unitOfWork,
        IUserAccountStore userAccounts,
        ICurrentUser currentUser)
    {
        _unitOfWork = unitOfWork;
        _userAccounts = userAccounts;
        _currentUser = currentUser;
    }

    public async Task<ProvisionCenterResponse> ProvisionCenterAsync(ProvisionCenterRequest request, CancellationToken cancellationToken = default)
    {
        if (!_currentUser.IsAuthenticated)
            throw new UnauthorizedAppException();

        if (!_currentUser.IsServiceProvider)
            throw new ForbiddenException("إنشاء المراكز متاح لمزود الخدمة فقط.");

        if (await _unitOfWork.Centers.ExistsByNameAsync(request.CenterName.Trim(), cancellationToken))
            throw new ConflictException("يوجد مركز بنفس الاسم.");

        var existingUser = await _userAccounts.FindByUserNameAsync(request.OwnerUserName.Trim(), cancellationToken);
        if (existingUser is not null)
            throw new ConflictException("اسم مستخدم المالك مستخدم مسبقاً.");

        var now = DateTimeOffset.UtcNow;
        var center = new Center
        {
            Id = Guid.NewGuid(),
            CenterName = request.CenterName.Trim(),
            IsActive = true,
            CreatedAtUtc = now,
            CreatedAt = now
        };

        _unitOfWork.Centers.Add(center);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var (succeeded, user, errors) = await _userAccounts.CreateOwnerAsync(
            request.OwnerUserName.Trim(),
            request.OwnerPassword,
            request.OwnerFullName.Trim(),
            request.OwnerEmail,
            center.Id,
            cancellationToken);

        if (!succeeded || user is null)
        {
            _unitOfWork.Centers.Remove(center);
            await _unitOfWork.SaveChangesAsync(cancellationToken);
            throw new BadRequestException(errors.Count > 0
                ? string.Join(" ", errors)
                : "تعذر إنشاء حساب المالك.");
        }

        return new ProvisionCenterResponse
        {
            CenterId = center.Id,
            CenterName = center.CenterName,
            OwnerUserId = user.Id,
            OwnerUserName = user.UserName ?? request.OwnerUserName
        };
    }
}
