using Application.Common.Paging;
using Application.Common.Security;
using Application.Dtos.Sales;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Entities.Gaming;
using Domain.Enums;
using Mapster;

namespace Application.Services.Sales;

public class SaleService : ISaleService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly CenterScopeGate _centerScopeGate;

    public SaleService(IUnitOfWork unitOfWork, CenterScopeGate centerScopeGate)
    {
        _unitOfWork = unitOfWork;
        _centerScopeGate = centerScopeGate;
    }

    public async Task<SaleDto> CreateAsync(CreateSaleRequest request, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);

        if (request.Items is null || request.Items.Count == 0)
            throw new BadRequestException("يجب إضافة عنصر بيع واحد على الأقل.");

        GamingSession? linkedSession = null;
        if (request.GamingSessionId is Guid sessionId)
        {
            linkedSession = await _unitOfWork.GamingSessions.GetByIdForCenterAsync(sessionId, centerId, cancellationToken)
                ?? throw new NotFoundException("جلسة اللعب", sessionId);

            if (linkedSession.Status != SessionStatus.Active)
                throw new ConflictException("يمكن ربط البيع بجلسة نشطة فقط.");

            if (linkedSession.CenterId != centerId)
                throw new ForbiddenException("لا يمكن ربط البيع بجلسة تابعة لمركز آخر.");
        }

        foreach (var item in request.Items)
        {
            if (item.Quantity <= 0)
                throw new BadRequestException("الكمية يجب أن تكون أكبر من صفر.");
            if (item.UnitPrice < 0)
                throw new BadRequestException("سعر الوحدة يجب ألا يكون سالباً.");
        }

        var now = DateTimeOffset.UtcNow;
        var saleNumber = await _unitOfWork.Sales.NextSaleNumberAsync(centerId, cancellationToken);
        var saleItems = request.Items.Select(i => new SaleItem
        {
            Id = Guid.NewGuid(),
            ItemName = i.ItemName.Trim(),
            Category = i.Category,
            Quantity = i.Quantity,
            UnitPrice = i.UnitPrice,
            LineTotal = i.Quantity * i.UnitPrice
        }).ToList();

        var sale = new Sale
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            SaleNumber = saleNumber,
            GamingSessionId = linkedSession?.Id,
            SaleDateTimeUtc = now,
            TotalAmount = saleItems.Sum(i => i.LineTotal),
            Items = saleItems,
            CreatedAt = now
        };

        foreach (var item in saleItems)
            item.SaleId = sale.Id;

        _unitOfWork.Sales.Add(sale);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        return MapSale(sale);
    }

    public async Task<SaleDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var sale = await _unitOfWork.Sales.GetByIdForCenterAsync(id, centerId, cancellationToken)
            ?? throw new NotFoundException("عملية البيع", id);
        return MapSale(sale);
    }

    /// <inheritdoc />
    public async Task<PagedResult<SaleDto>> ListAsync(DateTimeOffset? fromUtc, DateTimeOffset? toUtc, PageRequest page, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var from = fromUtc ?? DateTimeOffset.UtcNow.AddDays(-30);
        var to = toUtc ?? DateTimeOffset.UtcNow;
        var (sales, total) = await _unitOfWork.Sales.GetPageByCenterInRangeAsync(centerId, from, to, page.Skip, page.PageSize, cancellationToken);
        return PagedResult<SaleDto>.Create(sales.Select(MapSale).ToList(), total, page);
    }

    public async Task<IReadOnlyList<ItemSuggestionDto>> SuggestItemsAsync(string prefix, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        if (string.IsNullOrWhiteSpace(prefix))
            return Array.Empty<ItemSuggestionDto>();

        var suggestions = await _unitOfWork.Sales.SuggestItemsAsync(centerId, prefix.Trim(), 10, cancellationToken);
        return suggestions
            .Select(s => new ItemSuggestionDto { ItemName = s.ItemName, Category = s.Category })
            .ToList();
    }

    private static SaleDto MapSale(Sale sale) => new()
    {
        Id = sale.Id,
        CenterId = sale.CenterId,
        SaleNumber = sale.SaleNumber,
        GamingSessionId = sale.GamingSessionId,
        SaleDateTimeUtc = sale.SaleDateTimeUtc,
        TotalAmount = sale.TotalAmount,
        Items = sale.Items?.Select(i => i.Adapt<SaleItemDto>()).ToList() ?? new List<SaleItemDto>()
    };
}
