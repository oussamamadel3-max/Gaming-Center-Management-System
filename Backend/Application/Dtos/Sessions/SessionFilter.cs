using Domain.Enums;

namespace Application.Dtos.Sessions;

/// <summary>
/// Query filters for listing historical and active gaming sessions within the current center.
/// </summary>
public class SessionFilter
{
    public Guid? DeviceId { get; set; }
    public DeviceType? DeviceType { get; set; }
    public SessionStatus? Status { get; set; }
    public DateTimeOffset? FromUtc { get; set; }
    public DateTimeOffset? ToUtc { get; set; }
}
