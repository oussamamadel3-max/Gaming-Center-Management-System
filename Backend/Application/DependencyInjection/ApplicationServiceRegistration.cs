using Application.Common.Security;
using Application.Interfaces.Services;
using Application.Mappings;
using Application.Services.Auth;
using Application.Services.Centers;
using Application.Services.Dashboard;
using Application.Services.Devices;
using Application.Services.Expenses;
using Application.Services.Purchases;
using Application.Services.Reports;
using Application.Services.Sales;
using Application.Services.Sessions;
using FluentValidation;
using Mapster;
using Microsoft.Extensions.DependencyInjection;

namespace Application.DependencyInjection;

public static class ApplicationServiceRegistration
{
    public static IServiceCollection AddApplicationServices(this IServiceCollection services)
    {
        var config = TypeAdapterConfig.GlobalSettings;
        MappingConfig.Register(config);
        services.AddSingleton(config);

        services.AddValidatorsFromAssembly(typeof(ApplicationServiceRegistration).Assembly);

        services.AddScoped<CenterScopeGate>();

        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<IDeviceService, DeviceService>();
        services.AddScoped<IGamingSessionService, GamingSessionService>();
        services.AddScoped<ISaleService, SaleService>();
        services.AddScoped<IPurchaseService, PurchaseService>();
        services.AddScoped<IExpenseService, ExpenseService>();
        services.AddScoped<IReportService, ReportService>();
        services.AddScoped<IDashboardService, DashboardService>();
        services.AddScoped<ICenterProvisioningService, CenterProvisioningService>();

        return services;
    }
}
