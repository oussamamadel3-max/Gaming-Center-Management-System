using API.Infrastructure;
using Microsoft.AspNetCore.Mvc;

namespace API.Extensions;

public static class ApiBehaviorExtensions
{
    public static IServiceCollection AddApiValidationBehavior(this IServiceCollection services)
    {
        services.Configure<ApiBehaviorOptions>(options =>
        {
            options.InvalidModelStateResponseFactory = context =>
            {
                var errors = context.ModelState
                    .Where(kvp => kvp.Value?.Errors.Count > 0)
                    .ToDictionary(
                        kvp => string.IsNullOrWhiteSpace(kvp.Key) ? "general" : kvp.Key,
                        kvp => kvp.Value!.Errors
                            .Select(e => string.IsNullOrWhiteSpace(e.ErrorMessage)
                                ? "قيمة غير صالحة."
                                : e.ErrorMessage)
                            .Distinct()
                            .ToArray());

                return ApiResponse.ErrorResult(
                    "خطأ في التحقق من البيانات.",
                    "VALIDATION_ERROR",
                    errors,
                    StatusCodes.Status422UnprocessableEntity);
            };
        });

        return services;
    }
}
