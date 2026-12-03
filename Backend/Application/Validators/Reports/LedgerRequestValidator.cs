using Application.Dtos.Reports;
using FluentValidation;

namespace Application.Validators.Reports;

public class LedgerRequestValidator : AbstractValidator<LedgerRequest>
{
    public LedgerRequestValidator()
    {
        RuleFor(x => x.FromUtc)
            .NotEmpty().WithMessage("تاريخ البداية مطلوب.");

        RuleFor(x => x.ToUtc)
            .NotEmpty().WithMessage("تاريخ النهاية مطلوب.")
            .GreaterThanOrEqualTo(x => x.FromUtc)
            .WithMessage("تاريخ النهاية يجب أن يكون بعد أو يساوي تاريخ البداية.");
    }
}
