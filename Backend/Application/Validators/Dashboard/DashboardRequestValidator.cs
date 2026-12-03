using Application.Dtos.Dashboard;
using FluentValidation;

namespace Application.Validators.Dashboard;

public class DashboardRequestValidator : AbstractValidator<DashboardRequest>
{
    public DashboardRequestValidator()
    {
        RuleFor(x => x)
            .Must(x => x.FromUtc.HasValue == x.ToUtc.HasValue)
            .WithMessage("يجب تحديد تاريخ البداية والنهاية معاً، أو تركهما فارغين لاستخدام اليوم الحالي.");

        RuleFor(x => x.ToUtc)
            .GreaterThanOrEqualTo(x => x.FromUtc!.Value)
            .When(x => x.FromUtc.HasValue && x.ToUtc.HasValue)
            .WithMessage("تاريخ النهاية يجب أن يكون بعد أو يساوي تاريخ البداية.");
    }
}
