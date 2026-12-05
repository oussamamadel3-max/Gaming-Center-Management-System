using Application.Common.Security;
using Application.Common.Paging;
using Application.Dtos.Purchases;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Entities.Gaming;
using Mapster;

namespace Application.Services.Purchases;

public class PurchaseService : IPurchaseService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly CenterScopeGate _centerScopeGate;

    public PurchaseService(IUnitOfWork unitOfWork, CenterScopeGate centerScopeGate)
    {
        _unitOfWork = unitOfWork;
        _centerScopeGate = centerScopeGate;
    }

    public async Task<PurchaseDto> CreateAsync(CreatePurchaseRequest request, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);

        if (request.TotalPaidAmount <= 0)
            throw new BadRequestException("المبلغ الإجمالي المدفوع يجب أن يكون أكبر من صفر.");

        var purchase = new Purchase
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            ItemName = request.ItemName.Trim(),
            Category = request.Category,
            TotalPaidAmount = request.TotalPaidAmount,
            PurchaseDateTimeUtc = request.PurchaseDateTimeUtc ?? DateTimeOffset.UtcNow,
            Description = request.Description?.Trim(),
            CreatedAt = DateTimeOffset.UtcNow
        };

        _unitOfWork.Purchases.Add(purchase);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        return purchase.Adapt<PurchaseDto>();
    }

    public async Task<PurchaseDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var purchase = await _unitOfWork.Purchases.GetByIdForCenterAsync(id, centerId, cancellationToken)
            ?? throw new NotFoundException("عملية الشراء", id);
        return purchase.Adapt<PurchaseDto>();
    }

    /// <inheritdoc />
    public async Task<PagedResult<PurchaseDto>> ListAsync(DateTimeOffset? fromUtc, DateTimeOffset? toUtc, PageRequest page, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var from = fromUtc ?? DateTimeOffset.UtcNow.AddDays(-30);
        var to = toUtc ?? DateTimeOffset.UtcNow;
        var (items, total) = await _unitOfWork.Purchases.GetPageByCenterInRangeAsync(centerId, from, to, page.Skip, page.PageSize, cancellationToken);
        return PagedResult<PurchaseDto>.Create(items.Select(p => p.Adapt<PurchaseDto>()).ToList(), total, page);
    }
}
