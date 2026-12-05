using System.Net;
using Domain.Exceptions;

namespace Application.Exceptions;

public sealed class ConflictException : BusinessException
{
    public ConflictException(string message = "تعارض في البيانات.")
        : base(message, "CONFLICT", HttpStatusCode.Conflict)
    {
    }

    /// <summary>Conflict with an explicit API code such as <c>IDEMPOTENCY_MISMATCH</c> or <c>CONCURRENCY_CONFLICT</c>.</summary>
    public ConflictException(string message, string errorCode)
        : base(message, errorCode, HttpStatusCode.Conflict)
    {
    }
}
