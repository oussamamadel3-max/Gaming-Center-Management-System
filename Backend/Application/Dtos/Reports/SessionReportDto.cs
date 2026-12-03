using Domain.Enums;

namespace Application.Dtos.Reports;

public class SessionReportDto
{
    public int SessionCount { get; set; }
    public TimeSpan TotalPlayTime { get; set; }
    public decimal TotalPlayRevenue { get; set; }
    public IReadOnlyList<SessionRevenueByDeviceDto> ByDevice { get; set; } = Array.Empty<SessionRevenueByDeviceDto>();
    public IReadOnlyList<SessionRevenueByDeviceTypeDto> ByDeviceType { get; set; } = Array.Empty<SessionRevenueByDeviceTypeDto>();
}

public class SessionRevenueByDeviceDto
{
    public Guid DeviceId { get; set; }
    public string DeviceName { get; set; } = string.Empty;
    public int SessionCount { get; set; }
    public decimal Revenue { get; set; }
}

public class SessionRevenueByDeviceTypeDto
{
    public DeviceType DeviceType { get; set; }
    public int SessionCount { get; set; }
    public decimal Revenue { get; set; }
}
