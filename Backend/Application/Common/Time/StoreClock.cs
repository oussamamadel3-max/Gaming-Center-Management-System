using Application.Options;
using Microsoft.Extensions.Options;

namespace Application.Common.Time;

/// <summary>Resolves one time zone for every center from <see cref="StoreCalendarOptions"/>.</summary>
public sealed class StoreClock : IStoreClock
{
    private readonly TimeZoneInfo _zone;

    public StoreClock(IOptions<StoreCalendarOptions> options)
    {
        var id = string.IsNullOrWhiteSpace(options.Value.TimeZoneId)
            ? "Asia/Damascus"
            : options.Value.TimeZoneId.Trim();
        _zone = Resolve(id);
        TimeZoneId = id;
    }

    /// <inheritdoc />
    public string TimeZoneId { get; }

    /// <inheritdoc />
    public DateTimeOffset StartOfStoreDayUtc(DateTimeOffset utcNow)
    {
        var local = TimeZoneInfo.ConvertTime(utcNow, _zone);
        var startLocal = new DateTimeOffset(local.Year, local.Month, local.Day, 0, 0, 0, local.Offset);
        return startLocal.ToUniversalTime();
    }

    private static TimeZoneInfo Resolve(string id)
    {
        try
        {
            return TimeZoneInfo.FindSystemTimeZoneById(id);
        }
        catch (Exception ex) when (ex is TimeZoneNotFoundException or InvalidTimeZoneException)
        {
            // Windows often maps these IANA ids to a fixed UTC+3 zone name.
            if (id.Equals("Asia/Damascus", StringComparison.OrdinalIgnoreCase)
                || id.Equals("Asia/Riyadh", StringComparison.OrdinalIgnoreCase)
                || id.Equals("Asia/Baghdad", StringComparison.OrdinalIgnoreCase)
                || id.Equals("Asia/Kuwait", StringComparison.OrdinalIgnoreCase)
                || id.Equals("Asia/Qatar", StringComparison.OrdinalIgnoreCase))
            {
                foreach (var windowsId in new[] { "Syria Standard Time", "Arab Standard Time" })
                {
                    try
                    {
                        return TimeZoneInfo.FindSystemTimeZoneById(windowsId);
                    }
                    catch (Exception)
                    {
                        // try next
                    }
                }

                return TimeZoneInfo.CreateCustomTimeZone(id, TimeSpan.FromHours(3), id, id);
            }

            throw;
        }
    }
}
