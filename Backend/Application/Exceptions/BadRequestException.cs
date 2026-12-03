using System.Net;
using Domain.Exceptions;

namespace Application.Exceptions;

public sealed class BadRequestException : BusinessException
{
    public BadRequestException(string message = "طلب غير صالح.")
        : base(message, "BAD_REQUEST", HttpStatusCode.BadRequest)
    {
    }
}
