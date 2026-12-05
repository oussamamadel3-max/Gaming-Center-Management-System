namespace Application.Dtos.Dashboard;

public class DashboardDto
{
    public DateTimeOffset ServerUtcNow { get; set; }
    public DateTimeOffset FromUtc { get; set; }
    public DateTimeOffset ToUtc { get; set; }

    /// <summary>IANA zone used for the default "today" window. Same value for every center.</summary>
    public string StoreTimeZoneId { get; set; } = "Asia/Damascus";

    public int AvailableDevices { get; set; }
    public int BusyDevices { get; set; }
    public int MaintenanceDevices { get; set; }
    public int DisabledDevices { get; set; }
    public int ActiveSessions { get; set; }

    public int CompletedSessionsCount { get; set; }
    public int SalesCount { get; set; }

    public decimal PlayRevenue { get; set; }
    public decimal SalesRevenue { get; set; }
    public decimal Purchases { get; set; }
    public decimal OperationalExpenses { get; set; }

    public decimal TotalRevenue => PlayRevenue + SalesRevenue;
    public decimal TotalExpenses => Purchases + OperationalExpenses;
    public decimal NetProfit => TotalRevenue - TotalExpenses;
}
