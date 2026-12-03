namespace Application.Dtos.Centers;

public class ProvisionCenterResponse
{
    public Guid CenterId { get; set; }
    public string CenterName { get; set; } = string.Empty;
    public string OwnerUserId { get; set; } = string.Empty;
    public string OwnerUserName { get; set; } = string.Empty;
}
