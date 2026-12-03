using System.Net;

namespace Domain.Exceptions;

public abstract class BusinessException : Exception
{
    public string ErrorCode { get; }
    public HttpStatusCode Status { get; }
    public IDictionary<string, object?> Meta { get; }

    protected BusinessException(
        string message,
        string errorCode,
        HttpStatusCode status,
        IDictionary<string, object?>? meta = null)
        : base(message)
    {
        ErrorCode = errorCode;
        Status = status;
        Meta = meta ?? new Dictionary<string, object?>();
    }
}
