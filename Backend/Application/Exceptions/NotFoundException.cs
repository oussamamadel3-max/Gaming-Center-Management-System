using System.Net;
using Domain.Exceptions;

namespace Application.Exceptions;

public sealed class NotFoundException : BusinessException
{
    public NotFoundException(string message = "العنصر المطلوب غير موجود.")
        : base(message, "NOT_FOUND", HttpStatusCode.NotFound)
    {
    }

    public NotFoundException(string entityName, object key)
        : base($"{entityName} بالمعرّف '{key}' غير موجود.", "NOT_FOUND", HttpStatusCode.NotFound)
    {
    }
}
