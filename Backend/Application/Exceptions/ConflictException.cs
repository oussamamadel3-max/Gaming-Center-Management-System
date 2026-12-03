using System.Net;
using Domain.Exceptions;

namespace Application.Exceptions;

public sealed class ConflictException : BusinessException
{
    public ConflictException(string message = "تعارض في البيانات.")
        : base(message, "CONFLICT", HttpStatusCode.Conflict)
    {
    }
}
