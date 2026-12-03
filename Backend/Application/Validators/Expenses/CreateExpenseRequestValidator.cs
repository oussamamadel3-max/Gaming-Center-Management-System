using Application.Dtos.Expenses;
using FluentValidation;

namespace Application.Validators.Expenses;

public class CreateExpenseRequestValidator : AbstractValidator<CreateExpenseRequest>
{
    public CreateExpenseRequestValidator()
    {
        RuleFor(x => x.Category)
            .IsInEnum().WithMessage("تصنيف المصروف غير صالح.");

        RuleFor(x => x.Amount)
            .GreaterThan(0).WithMessage("مبلغ المصروف يجب أن يكون أكبر من صفر.");

        RuleFor(x => x.Description)
            .MaximumLength(500).WithMessage("الوصف يجب ألا يتجاوز 500 حرف.")
            .When(x => x.Description is not null);
    }
}
