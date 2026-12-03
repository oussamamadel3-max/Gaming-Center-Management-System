using Application.Dtos.Sessions;
using FluentValidation;

namespace Application.Validators.Sessions;

/// <summary>
/// Validates query filters for listing gaming sessions.
/// </summary>
public class SessionFilterValidator : AbstractValidator<SessionFilter>
{
    public SessionFilterValidator()
    {
        RuleFor(x => x.ToUtc)
            .GreaterThanOrEqualTo(x => x.FromUtc!.Value)
            .When(x => x.FromUtc.HasValue && x.ToUtc.HasValue)
            .WithMessage("تاريخ النهاية يجب أن يكون بعد أو يساوي تاريخ البداية.");

        RuleFor(x => x.DeviceType)
            .IsInEnum()
            .When(x => x.DeviceType.HasValue)
            .WithMessage("نوع الجهاز غير صالح.");

        RuleFor(x => x.Status)
            .IsInEnum()
            .When(x => x.Status.HasValue)
            .WithMessage("حالة الجلسة غير صالحة.");
    }
}
