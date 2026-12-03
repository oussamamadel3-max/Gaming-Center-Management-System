using Microsoft.AspNetCore.Mvc;

namespace API.Infrastructure;

public static class ApiResponse
{
    public static IResult Success(string message, object? data = null, int status = StatusCodes.Status200OK)
    {
        return Results.Json(new
        {
            success = true,
            message,
            data = data ?? new { }
        }, statusCode: status);
    }

    public static IResult Error(
        string message,
        string code,
        object? errors = null,
        int status = StatusCodes.Status400BadRequest)
    {
        return Results.Json(new
        {
            success = false,
            code,
            message,
            errors = errors ?? new { }
        }, statusCode: status);
    }

    public static ObjectResult ErrorResult(
        string message,
        string code,
        object? errors = null,
        int status = StatusCodes.Status400BadRequest)
    {
        return new ObjectResult(new
        {
            success = false,
            code,
            message,
            errors = errors ?? new { }
        })
        {
            StatusCode = status
        };
    }
}
