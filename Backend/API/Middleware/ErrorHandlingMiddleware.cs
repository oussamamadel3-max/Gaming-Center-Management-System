using API.Infrastructure;
using Domain.Exceptions;
using Microsoft.EntityFrameworkCore;
using System.Net;

namespace API.Middleware;

public class ErrorHandlingMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<ErrorHandlingMiddleware> _logger;

    public ErrorHandlingMiddleware(RequestDelegate next, ILogger<ErrorHandlingMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (Exception ex)
        {
            await HandleExceptionAsync(context, ex);
        }
    }

    private async Task HandleExceptionAsync(HttpContext context, Exception exception)
    {
        IResult response;

        switch (exception)
        {
            case ValidationException validationEx:
                response = ApiResponse.Error(
                    validationEx.Message,
                    validationEx.ErrorCode,
                    validationEx.Errors,
                    (int)validationEx.Status);
                _logger.LogWarning("VALIDATION: {Message}", validationEx.Message);
                break;

            case FluentValidation.ValidationException fluentEx:
                var errors = fluentEx.Errors
                    .GroupBy(e => e.PropertyName)
                    .ToDictionary(
                        g => string.IsNullOrWhiteSpace(g.Key) ? "general" : g.Key,
                        g => g.Select(e => e.ErrorMessage).Distinct().ToArray());
                response = ApiResponse.Error(
                    "خطأ في التحقق من البيانات.",
                    "VALIDATION_ERROR",
                    errors,
                    StatusCodes.Status422UnprocessableEntity);
                break;

            case BusinessException bizEx:
                response = ApiResponse.Error(
                    bizEx.Message,
                    bizEx.ErrorCode,
                    bizEx.Meta.Count > 0 ? bizEx.Meta : null,
                    (int)bizEx.Status);
                _logger.LogWarning("BUSINESS: {Code} {Message}", bizEx.ErrorCode, bizEx.Message);
                break;

            case UnauthorizedAccessException:
                response = ApiResponse.Error(
                    "غير مسموح بالوصول لهذا المورد.",
                    "UNAUTHORIZED_ACCESS",
                    status: (int)HttpStatusCode.Unauthorized);
                break;

            case KeyNotFoundException:
                response = ApiResponse.Error(
                    "المورد المطلوب غير موجود.",
                    "RESOURCE_NOT_FOUND",
                    status: (int)HttpStatusCode.NotFound);
                break;

            case DbUpdateException dbEx when IsUniqueViolation(dbEx):
                response = ApiResponse.Error(
                    "تعارض في البيانات: القيمة موجودة مسبقاً.",
                    "DATABASE_CONFLICT",
                    status: (int)HttpStatusCode.Conflict);
                break;

            case DbUpdateException dbEx:
                _logger.LogError(dbEx, "DATABASE UPDATE ERROR");
                response = ApiResponse.Error(
                    "حدث خطأ أثناء حفظ البيانات في قاعدة البيانات.",
                    "DATABASE_ERROR",
                    status: (int)HttpStatusCode.InternalServerError);
                break;

            default:
                _logger.LogError(exception, "UNHANDLED EXCEPTION");
                response = ApiResponse.Error(
                    "عذراً، حدث خطأ غير متوقع أثناء معالجة طلبك.",
                    "UNEXPECTED_SERVER_ERROR",
                    status: (int)HttpStatusCode.InternalServerError);
                break;
        }

        await response.ExecuteAsync(context);
    }

    private static bool IsUniqueViolation(DbUpdateException ex)
        => ex.InnerException is Npgsql.PostgresException { SqlState: "23505" };
}

public static class ErrorHandlingMiddlewareExtensions
{
    public static IApplicationBuilder UseErrorHandling(this IApplicationBuilder app)
        => app.UseMiddleware<ErrorHandlingMiddleware>();
}
