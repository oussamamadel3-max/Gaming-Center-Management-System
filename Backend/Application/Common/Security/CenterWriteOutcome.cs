namespace Application.Common.Security;

/// <summary>Result of a conditional center update guarded by <c>UpdatedAt</c>.</summary>
public enum CenterWriteOutcome
{
    Updated,
    Missing,
    Conflict
}
