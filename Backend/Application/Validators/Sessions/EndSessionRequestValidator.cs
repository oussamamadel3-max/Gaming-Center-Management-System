using Application.Dtos.Sessions;
using FluentValidation;

namespace Application.Validators.Sessions;

public class EndSessionRequestValidator : AbstractValidator<EndSessionRequest>
{
    public EndSessionRequestValidator()
    {
        RuleFor(x => x.ManualPlayCost)
            .GreaterThanOrEqualTo(0).WithMessage("تكلفة اللعب اليدوية يجب أن تكون صفراً أو أكبر.");
    }
}
