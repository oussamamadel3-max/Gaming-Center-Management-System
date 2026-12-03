using System.Net;
using Domain.Exceptions;

namespace Application.Exceptions;

public sealed class ForbiddenException : BusinessException
{
    public ForbiddenException(string message = "غير مصرح بتنفيذ هذه العملية.")
        : base(message, "FORBIDDEN", HttpStatusCode.Forbidden)
    {
    }
}
