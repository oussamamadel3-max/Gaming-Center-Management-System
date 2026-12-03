namespace Application.Dtos.Dashboard;

public class DashboardRequest
{
    public DateTimeOffset? FromUtc { get; set; }
    public DateTimeOffset? ToUtc { get; set; }
}
