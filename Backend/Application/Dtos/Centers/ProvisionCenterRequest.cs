namespace Application.Dtos.Centers;

public class ProvisionCenterRequest
{
    public string CenterName { get; set; } = string.Empty;
    public string OwnerUserName { get; set; } = string.Empty;
    public string OwnerPassword { get; set; } = string.Empty;
    public string OwnerFullName { get; set; } = string.Empty;
    public string? OwnerEmail { get; set; }
}
