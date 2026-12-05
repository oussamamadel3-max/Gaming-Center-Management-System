using Application.Common.Time;
using Application.Options;
using Microsoft.Extensions.Options;

namespace Application.Tests.Common;

public class StoreClockTests
{
    [Fact]
    public void StartOfStoreDayUtc_UsesStoreLocalMidnight_NotUtcMidnight()
    {
        var clock = new StoreClock(Microsoft.Extensions.Options.Options.Create(new StoreCalendarOptions { TimeZoneId = "Asia/Damascus" }));
        // 2026-12-05 01:30 in Asia/Damascus (== 2026-12-04 22:30 UTC); Syria is permanently UTC+3.
        var utcNow = new DateTimeOffset(2026, 12, 4, 22, 30, 0, TimeSpan.Zero);

        var start = clock.StartOfStoreDayUtc(utcNow);

        Assert.Equal(new DateTimeOffset(2026, 12, 4, 21, 0, 0, TimeSpan.Zero), start);
    }
}
