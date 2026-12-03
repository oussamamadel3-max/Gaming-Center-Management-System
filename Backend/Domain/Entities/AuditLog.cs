namespace Domain.Entities;

/// <summary>Append-only audit trail.</summary>
public class AuditLog
{
    public long Id { get; set; }
    public Guid EventId { get; set; } = Guid.NewGuid();
    public string? UserId { get; set; }
    public string? UserName { get; set; }
    public string Action { get; set; } = string.Empty;
    public string EntityName { get; set; } = string.Empty;
    public long? RecordId { get; set; }
    public Guid? RecordGuid { get; set; }
    public string? OldValues { get; set; }
    public string? NewValues { get; set; }
    public string Outcome { get; set; } = "Success";
    public string? UserAgent { get; set; }
    public string? IpAddress { get; set; }
    public Guid? CenterId { get; set; }
    public DateTimeOffset CreatedAtUtc { get; set; } = DateTimeOffset.UtcNow;
}
