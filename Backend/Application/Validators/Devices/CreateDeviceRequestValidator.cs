using Application.Dtos.Devices;
using Domain.Enums;
using FluentValidation;

namespace Application.Validators.Devices;

public class CreateDeviceRequestValidator : AbstractValidator<CreateDeviceRequest>
{
    public CreateDeviceRequestValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty().WithMessage("اسم الجهاز مطلوب.")
            .MaximumLength(100).WithMessage("اسم الجهاز يجب ألا يتجاوز 100 حرف.");

        RuleFor(x => x.DeviceType)
            .IsInEnum().WithMessage("نوع الجهاز غير صالح.");

        RuleFor(x => x.IndicativeHourlyRate)
            .GreaterThanOrEqualTo(0).WithMessage("سعر الساعة الاسترشادي يجب ألا يكون سالباً.");

        RuleFor(x => x.Status)
            .IsInEnum().WithMessage("حالة الجهاز غير صالحة.")
            .Must(s => s != DeviceStatus.Busy)
            .WithMessage("لا يمكن إنشاء جهاز بحالة مشغول.");
    }
}
