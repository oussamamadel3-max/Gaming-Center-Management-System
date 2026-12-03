namespace Application.Dtos.Dashboard;

public class DashboardDto
{
    public DateTimeOffset ServerUtcNow { get; set; }
    public int AvailableDevices { get; set; }
    public int BusyDevices { get; set; }
    public int MaintenanceDevices { get; set; }
    public int DisabledDevices { get; set; }
    public int ActiveSessions { get; set; }
    public decimal TodayPlayRevenue { get; set; }
    public decimal TodaySalesRevenue { get; set; }
    public decimal TodayPurchases { get; set; }
    public decimal TodayExpenses { get; set; }
    public decimal TodayNetProfit => (TodayPlayRevenue + TodaySalesRevenue) - (TodayPurchases + TodayExpenses);
}
