using Application.Dtos.Sales;
using FluentValidation;

namespace Application.Validators.Sales;

public class CreateSaleRequestValidator : AbstractValidator<CreateSaleRequest>
{
    public CreateSaleRequestValidator()
    {
        RuleFor(x => x.Items)
            .NotEmpty().WithMessage("يجب إضافة عنصر بيع واحد على الأقل.");

        RuleForEach(x => x.Items).SetValidator(new SaleItemRequestValidator());
    }
}

public class SaleItemRequestValidator : AbstractValidator<SaleItemRequest>
{
    public SaleItemRequestValidator()
    {
        RuleFor(x => x.ItemName)
            .NotEmpty().WithMessage("اسم المادة مطلوب.")
            .MaximumLength(200).WithMessage("اسم المادة يجب ألا يتجاوز 200 حرف.");

        RuleFor(x => x.Category)
            .IsInEnum().WithMessage("تصنيف المادة غير صالح.");

        RuleFor(x => x.Quantity)
            .GreaterThan(0).WithMessage("الكمية يجب أن تكون أكبر من صفر.");

        RuleFor(x => x.UnitPrice)
            .GreaterThanOrEqualTo(0).WithMessage("سعر الوحدة يجب ألا يكون سالباً.");
    }
}
