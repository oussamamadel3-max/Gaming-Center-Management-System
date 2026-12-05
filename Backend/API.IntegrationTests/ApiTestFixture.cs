using Domain.Entities.Auth;
using Infrastructure.Identity.Services;
using Infrastructure.Persistence;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace API.IntegrationTests;

/// <summary>
/// Shared `WebApplicationFactory` for real HTTP-contract tests (`TASK-011`): boots the API in
/// the `Testing` environment against the real `gaming_center_test` PostgreSQL database, applies
/// pending migrations, and seeds the role/permission catalog (`DbInitializer`) plus one
/// `ServiceProvider` test account, since `Program.cs` skips `DbInitializer.SeedAsync` entirely
/// when `IsEnvironment("Testing")`. Set <see cref="EnforceCsrf"/> to exercise the cookie-based
/// CSRF path (`DEF-01`) instead of the default Testing-environment CSRF bypass.
/// </summary>
public class ApiTestFixture : WebApplicationFactory<Program>, IAsyncLifetime
{
    public const string ServiceProviderUserName = "it_provider";
    public const string ServiceProviderPassword = "IntegrationTest!1";
    public const string TestingSigningKey = "TESTING_ONLY_CHANGE_ME_LONG_RANDOM_SECRET_KEY_32+";

    static ApiTestFixture()
    {
        Environment.SetEnvironmentVariable("Jwt__SigningKey", TestingSigningKey);
    }

    private static int _clientSequence;

    protected virtual bool EnforceCsrf => false;

    /// <summary>
    /// Gives each test client its own address for the auth rate-limit policy.
    /// The header is read only when the API environment is Testing.
    /// </summary>
    protected override void ConfigureClient(HttpClient client)
    {
        base.ConfigureClient(client);
        var sequence = Interlocked.Increment(ref _clientSequence);
        client.DefaultRequestHeaders.TryAddWithoutValidation(
            "X-Test-Ip",
            $"10.255.{(sequence / 250) % 250}.{sequence % 250 + 1}");
    }

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseSetting("environment", "Testing");

        if (EnforceCsrf)
        {
            builder.ConfigureAppConfiguration((_, config) =>
            {
                config.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Auth:DisableCsrfValidation"] = "false"
                });
            });
        }
    }

    async Task IAsyncLifetime.InitializeAsync()
    {
        using var scope = Services.CreateScope();
        var sp = scope.ServiceProvider;
        var db = sp.GetRequiredService<AppDbContext>();
        await db.Database.MigrateAsync();

        await DbInitializer.SeedAsync(Services);

        var userManager = sp.GetRequiredService<UserManager<User>>();
        var existing = await userManager.FindByNameAsync(ServiceProviderUserName);
        if (existing is not null)
            return;

        var user = new User
        {
            UserName = ServiceProviderUserName,
            Email = $"{ServiceProviderUserName}@local.test",
            FullName = "Integration Test Service Provider",
            IsActive = true,
            EmailConfirmed = true,
            CreationDate = DateTimeOffset.UtcNow
        };

        var created = await userManager.CreateAsync(user, ServiceProviderPassword);
        if (!created.Succeeded)
            throw new InvalidOperationException(string.Join("; ", created.Errors.Select(e => e.Description)));

        await userManager.AddToRoleAsync(user, UserAccountStore.ServiceProviderRole);

        var roleManager = sp.GetRequiredService<RoleManager<Role>>();
        var role = await roleManager.FindByNameAsync(UserAccountStore.ServiceProviderRole);
        if (role is not null)
        {
            db.UserRoleAssociations.Add(new UserRoleAssociation { UserId = user.Id, RoleId = role.Id });
            await db.SaveChangesAsync();
        }
    }

    async Task IAsyncLifetime.DisposeAsync()
    {
        await Task.CompletedTask;
    }
}

/// <summary>Same as <see cref="ApiTestFixture"/> but with CSRF validation actually enforced, to exercise the cookie-auth CSRF path.</summary>
public sealed class CsrfEnforcedApiTestFixture : ApiTestFixture
{
    protected override bool EnforceCsrf => true;
}

[CollectionDefinition("Api")]
public class ApiCollection : ICollectionFixture<ApiTestFixture>;

[CollectionDefinition("Api CSRF-enforced")]
public class CsrfEnforcedApiCollection : ICollectionFixture<CsrfEnforcedApiTestFixture>;
