namespace Application.Common.Security;

/// <summary>
/// Keeps Staging and Production off the development and test databases, and limits the demo system-owner seed to Development.
/// </summary>
public static class EnvironmentBoundary
{
    public const string DevelopmentDatabase = "gaming_center";
    public const string TestingDatabase = "gaming_center_test";

    /// <summary>True only for the local Development host. Staging, Production, and Testing do not receive the demo system owner.</summary>
    public static bool AllowsDemoSystemOwner(string environmentName)
        => string.Equals(environmentName, "Development", StringComparison.OrdinalIgnoreCase);

    /// <summary>
    /// Staging and Production must name their own database and must not use <c>gaming_center</c> or <c>gaming_center_test</c>.
    /// They also require a JWT signing key of at least 32 characters supplied outside committed files.
    /// </summary>
    public static void EnsureRemoteEnvironmentIsolated(string environmentName, string? connectionString, string? signingKey)
    {
        if (!IsRemote(environmentName))
            return;

        if (string.IsNullOrWhiteSpace(signingKey) || signingKey.Length < 32)
            throw new InvalidOperationException("Jwt:SigningKey must be supplied by the environment for Staging and Production.");

        var database = ReadDatabaseName(connectionString);
        if (string.IsNullOrWhiteSpace(database))
            throw new InvalidOperationException($"A dedicated database is required for {environmentName}.");

        if (database.Equals(DevelopmentDatabase, StringComparison.OrdinalIgnoreCase)
            || database.Equals(TestingDatabase, StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException(
                $"{environmentName} must not use the {database} database.");
        }
    }

    /// <summary>Reads the <c>Database</c> or <c>db</c> key from an Npgsql connection string.</summary>
    public static string? ReadDatabaseName(string? connectionString)
    {
        if (string.IsNullOrWhiteSpace(connectionString))
            return null;

        foreach (var part in connectionString.Split(';', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries))
        {
            var separator = part.IndexOf('=');
            if (separator <= 0)
                continue;

            var key = part[..separator].Trim();
            if (key.Equals("Database", StringComparison.OrdinalIgnoreCase)
                || key.Equals("db", StringComparison.OrdinalIgnoreCase))
            {
                var value = part[(separator + 1)..].Trim();
                return value.Length == 0 ? null : value;
            }
        }

        return null;
    }

    private static bool IsRemote(string environmentName)
        => string.Equals(environmentName, "Staging", StringComparison.OrdinalIgnoreCase)
           || string.Equals(environmentName, "Production", StringComparison.OrdinalIgnoreCase);
}
