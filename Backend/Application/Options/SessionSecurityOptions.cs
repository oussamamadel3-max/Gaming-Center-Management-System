namespace Application.Options;

public class SessionSecurityOptions
{
    public const string SectionName = "SessionSecurity";

    public int AccessTokenMinutes { get; set; } = 15;
    public int RefreshTokenDays { get; set; } = 30;
}
