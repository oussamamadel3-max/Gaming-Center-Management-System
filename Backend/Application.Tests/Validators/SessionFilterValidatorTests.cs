using Application.Dtos.Sessions;
using Application.Validators.Sessions;
using Domain.Enums;

namespace Application.Tests.Validators;

public class SessionFilterValidatorTests
{
    private readonly SessionFilterValidator _validator = new();

    [Fact]
    public void EmptyFilter_Passes()
    {
        var result = _validator.Validate(new SessionFilter());
        Assert.True(result.IsValid);
    }

    [Fact]
    public void ValidRangeAndEnums_Passes()
    {
        var now = DateTimeOffset.UtcNow;
        var result = _validator.Validate(new SessionFilter
        {
            DeviceId = Guid.NewGuid(),
            DeviceType = DeviceType.PlayStation,
            Status = SessionStatus.Completed,
            FromUtc = now.AddDays(-7),
            ToUtc = now
        });

        Assert.True(result.IsValid);
    }

    [Fact]
    public void ToUtcBeforeFromUtc_FailsWithArabicMessage()
    {
        var now = DateTimeOffset.UtcNow;
        var result = _validator.Validate(new SessionFilter
        {
            FromUtc = now,
            ToUtc = now.AddMinutes(-1)
        });

        Assert.False(result.IsValid);
        Assert.Contains(result.Errors, e => e.ErrorMessage.Contains("تاريخ النهاية"));
    }

    [Fact]
    public void InvalidStatus_Fails()
    {
        var result = _validator.Validate(new SessionFilter
        {
            Status = (SessionStatus)999
        });

        Assert.False(result.IsValid);
    }
}
