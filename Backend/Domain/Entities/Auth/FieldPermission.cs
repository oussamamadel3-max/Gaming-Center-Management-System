using Domain.Enums;

namespace Domain.Entities.Auth;

public class FieldPermission
{
    public int Id { get; set; }
    public string EntityName { get; set; } = string.Empty;
    public string FieldName { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public FieldAccessType DefaultAccess { get; set; } = FieldAccessType.None;
    public bool IsActive { get; set; } = true;
}
