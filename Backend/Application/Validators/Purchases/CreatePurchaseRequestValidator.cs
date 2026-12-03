using Application.Dtos.Purchases;
using FluentValidation;

namespace Application.Validators.Purchases;

public class CreatePurchaseRequestValidator : AbstractValidator<CreatePurchaseRequest>
{
    public CreatePurchaseRequestValidator()
    {
        RuleFor(x => x.ItemName)
            .NotEmpty().WithMessage("اسم المادة مطلوب.")
            .MaximumLength(200).WithMessage("اسم المادة يجب ألا يتجاوز 200 حرف.");

        RuleFor(x => x.Category)
            .IsInEnum().WithMessage("تصنيف المادة غير صالح.");

        RuleFor(x => x.TotalPaidAmount)
            .GreaterThan(0).WithMessage("المبلغ الإجمالي المدفوع يجب أن يكون أكبر من صفر.");

        RuleFor(x => x.Description)
            .MaximumLength(500).WithMessage("الوصف يجب ألا يتجاوز 500 حرف.")
            .When(x => x.Description is not null);
    }
}
