using Application.Dtos.Devices;
using Application.Dtos.Expenses;
using Application.Dtos.Purchases;
using Application.Dtos.Sales;
using Domain.Entities.Gaming;
using Mapster;

namespace Application.Mappings;

public static class MappingConfig
{
    public static void Register(TypeAdapterConfig config)
    {
        config.NewConfig<Device, DeviceDto>();
        config.NewConfig<SaleItem, SaleItemDto>();
        config.NewConfig<Sale, SaleDto>()
            .Map(dest => dest.Items, src => src.Items);
        config.NewConfig<Purchase, PurchaseDto>();
        config.NewConfig<OperationalExpense, ExpenseDto>();
    }
}
