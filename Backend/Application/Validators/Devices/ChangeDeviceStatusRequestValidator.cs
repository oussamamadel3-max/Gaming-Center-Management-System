using Application.Dtos.Devices;
using Domain.Enums;
using FluentValidation;

namespace Application.Validators.Devices;

public class ChangeDeviceStatusRequestValidator : AbstractValidator<ChangeDeviceStatusRequest>
{
    public ChangeDeviceStatusRequestValidator()
    {
        RuleFor(x => x.Status)
            .IsInEnum().WithMessage("حالة الجهاز غير صالحة.")
            .Must(s => s != DeviceStatus.Busy)
            .WithMessage("لا يمكن تعيين حالة مشغول يدوياً؛ تُعيَّن تلقائياً عند بدء الجلسة.");
    }
}
