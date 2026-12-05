namespace Application.Options;

/// <summary>
/// One store calendar for every center. Dates stay UTC in the database; "today" uses this zone.
/// Named to avoid clashing with Identity's <c>StoreOptions</c>.
/// </summary>
public sealed class StoreCalendarOptions
{
    public const string SectionName = "Store";

    /// <summary>IANA time zone id shared by all centers (Syria: Asia/Damascus).</summary>
    public string TimeZoneId { get; set; } = "Asia/Damascus";
}
