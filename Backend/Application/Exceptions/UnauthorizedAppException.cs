using System.Net;
using Domain.Exceptions;

namespace Application.Exceptions;

public sealed class UnauthorizedAppException : BusinessException
{
    public UnauthorizedAppException(string message = "يجب تسجيل الدخول للمتابعة.")
        : base(message, "UNAUTHORIZED", HttpStatusCode.Unauthorized)
    {
    }
}
