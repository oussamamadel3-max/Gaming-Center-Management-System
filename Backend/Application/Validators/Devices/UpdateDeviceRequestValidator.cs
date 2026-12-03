using Application.Dtos.Devices;
using FluentValidation;

namespace Application.Validators.Devices;

public class UpdateDeviceRequestValidator : AbstractValidator<UpdateDeviceRequest>
{
    public UpdateDeviceRequestValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty().WithMessage("اسم الجهاز مطلوب.")
            .MaximumLength(100).WithMessage("اسم الجهاز يجب ألا يتجاوز 100 حرف.");

        RuleFor(x => x.DeviceType)
            .IsInEnum().WithMessage("نوع الجهاز غير صالح.");

        RuleFor(x => x.IndicativeHourlyRate)
            .GreaterThanOrEqualTo(0).WithMessage("سعر الساعة الاسترشادي يجب ألا يكون سالباً.");
    }
}
