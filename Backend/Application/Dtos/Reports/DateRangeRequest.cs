namespace Application.Dtos.Reports;

public class DateRangeRequest
{
    public DateTimeOffset FromUtc { get; set; }
    public DateTimeOffset ToUtc { get; set; }
}
