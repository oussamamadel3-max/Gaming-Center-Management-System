using Application.Exceptions;

namespace Application.Common.Security;

/// <summary>
/// Enforces tenant isolation by CenterId (replaces FormationActionGate).
/// </summary>
public sealed class CenterScopeGate
{
    private readonly ICurrentUser _currentUser;

    public CenterScopeGate(ICurrentUser currentUser)
    {
        _currentUser = currentUser;
    }

    /// <summary>
    /// Rejects access to a center the caller does not own.
    /// The system owner is rejected as well: this role manages accounts only.
    /// </summary>
    public void EnsureCenterAccess(Guid centerId)
    {
        if (!_currentUser.IsAuthenticated)
            throw new UnauthorizedAppException();

        if (_currentUser.IsServiceProvider || _currentUser.CenterId is null || _currentUser.CenterId.Value != centerId)
            throw new ForbiddenException("غير مصرح بالوصول إلى بيانات هذا المركز.");
    }

    public Guid RequireCenterId()
    {
        if (!_currentUser.IsAuthenticated)
            throw new UnauthorizedAppException();

        if (_currentUser.IsServiceProvider)
            throw new ForbiddenException("يتطلب هذا الإجراء معرّف مركز محدد.");

        if (_currentUser.CenterId is null || _currentUser.CenterId == Guid.Empty)
            throw new ForbiddenException("حساب المستخدم غير مرتبط بمركز.");

        return _currentUser.CenterId.Value;
    }
}
