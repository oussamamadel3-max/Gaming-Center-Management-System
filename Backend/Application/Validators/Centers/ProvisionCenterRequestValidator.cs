using Application.Dtos.Centers;
using FluentValidation;

namespace Application.Validators.Centers;

public class ProvisionCenterRequestValidator : AbstractValidator<ProvisionCenterRequest>
{
    public ProvisionCenterRequestValidator()
    {
        RuleFor(x => x.CenterName)
            .NotEmpty().WithMessage("اسم المركز مطلوب.")
            .MaximumLength(200).WithMessage("اسم المركز يجب ألا يتجاوز 200 حرف.");

        RuleFor(x => x.OwnerUserName)
            .NotEmpty().WithMessage("اسم مستخدم المالك مطلوب.")
            .MinimumLength(3).WithMessage("اسم المستخدم يجب ألا يقل عن 3 أحرف.")
            .MaximumLength(100).WithMessage("اسم المستخدم يجب ألا يتجاوز 100 حرف.");

        RuleFor(x => x.OwnerPassword)
            .NotEmpty().WithMessage("كلمة مرور المالك مطلوبة.")
            .MinimumLength(8).WithMessage("كلمة المرور يجب ألا تقل عن 8 أحرف.");

        RuleFor(x => x.OwnerFullName)
            .NotEmpty().WithMessage("الاسم الكامل للمالك مطلوب.")
            .MaximumLength(200).WithMessage("الاسم الكامل يجب ألا يتجاوز 200 حرف.");

        RuleFor(x => x.OwnerEmail)
            .EmailAddress().WithMessage("البريد الإلكتروني غير صالح.")
            .When(x => !string.IsNullOrWhiteSpace(x.OwnerEmail));
    }
}
