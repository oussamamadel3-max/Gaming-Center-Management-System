namespace Application.Common.Time;

/// <summary>Converts between UTC and the single store calendar used by every center.</summary>
public interface IStoreClock
{
    /// <summary>Configured IANA id (or the resolved Windows equivalent label).</summary>
    string TimeZoneId { get; }

    /// <summary>Start of the store-local calendar day that contains <paramref name="utcNow"/>, as UTC.</summary>
    DateTimeOffset StartOfStoreDayUtc(DateTimeOffset utcNow);
}
