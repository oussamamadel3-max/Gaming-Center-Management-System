using System.Net;
using Domain.Exceptions;

namespace Application.Exceptions;

/// <summary>
/// Operational request rejected because the center subscription window is missing or closed.
/// Profile, password change, and logout do not raise this exception.
/// </summary>
public sealed class SubscriptionInactiveException : BusinessException
{
    public SubscriptionInactiveException()
        : base(
            "الاشتراك غير فعّال. يمكنك عرض الملف الشخصي وتغيير كلمة المرور فقط.",
            "SUBSCRIPTION_INACTIVE",
            HttpStatusCode.Forbidden)
    {
    }
}
