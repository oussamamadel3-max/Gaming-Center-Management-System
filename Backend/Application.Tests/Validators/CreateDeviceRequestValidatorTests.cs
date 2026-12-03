using Application.Dtos.Devices;
using Application.Validators.Devices;
using Domain.Enums;

namespace Application.Tests.Validators;

public class CreateDeviceRequestValidatorTests
{
    private readonly CreateDeviceRequestValidator _validator = new();

    [Fact]
    public void ValidRequest_Passes()
    {
        var result = _validator.Validate(new CreateDeviceRequest
        {
            Name = "PS5-1",
            DeviceType = DeviceType.PlayStation,
            IndicativeHourlyRate = 5,
            Status = DeviceStatus.Available
        });

        Assert.True(result.IsValid);
    }

    [Fact]
    public void BusyStatus_FailsWithArabicMessage()
    {
        var result = _validator.Validate(new CreateDeviceRequest
        {
            Name = "PC-1",
            DeviceType = DeviceType.PC,
            IndicativeHourlyRate = 3,
            Status = DeviceStatus.Busy
        });

        Assert.False(result.IsValid);
        Assert.Contains(result.Errors, e => e.ErrorMessage.Contains("مشغول"));
    }

    [Fact]
    public void NegativeRate_Fails()
    {
        var result = _validator.Validate(new CreateDeviceRequest
        {
            Name = "PC-2",
            DeviceType = DeviceType.PC,
            IndicativeHourlyRate = -1,
            Status = DeviceStatus.Available
        });

        Assert.False(result.IsValid);
        Assert.Contains(result.Errors, e => e.PropertyName == nameof(CreateDeviceRequest.IndicativeHourlyRate));
    }

    [Fact]
    public void EmptyName_Fails()
    {
        var result = _validator.Validate(new CreateDeviceRequest
        {
            Name = "",
            DeviceType = DeviceType.PC,
            IndicativeHourlyRate = 1,
            Status = DeviceStatus.Available
        });

        Assert.False(result.IsValid);
        Assert.Contains(result.Errors, e => e.PropertyName == nameof(CreateDeviceRequest.Name));
    }
}
