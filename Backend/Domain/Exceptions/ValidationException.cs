using System.Net;

namespace Domain.Exceptions;

public sealed class ValidationException : BusinessException
{
    public IDictionary<string, string[]> Errors { get; }

    public ValidationException(string message, IDictionary<string, string[]> errors)
        : base(message, "VALIDATION_ERROR", HttpStatusCode.UnprocessableEntity)
    {
        Errors = errors;
    }

    public ValidationException(IDictionary<string, string[]> errors)
        : this("خطأ في التحقق من البيانات.", errors)
    {
    }
}
