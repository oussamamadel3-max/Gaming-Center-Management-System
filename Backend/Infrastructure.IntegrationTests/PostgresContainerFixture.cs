using Application.Common.Security;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Testcontainers.PostgreSql;

namespace Infrastructure.IntegrationTests;

/// <summary>
/// Spins up a throwaway PostgreSQL container (Testcontainers/Docker Desktop) once per test
/// collection, applies every EF Core migration against it end-to-end (`TASK-012`), and exposes
/// a fresh <see cref="AppDbContext"/> per call so each test starts from the same migrated,
/// otherwise-empty schema.
/// </summary>
public class PostgresContainerFixture : IAsyncLifetime
{
    private PostgreSqlContainer? _container;

    public string ConnectionString { get; private set; } = string.Empty;

    public async Task InitializeAsync()
    {
        _container = new PostgreSqlBuilder()
            .WithImage("postgres:16-alpine")
            .WithDatabase("gaming_center_itest")
            .WithUsername("postgres")
            .WithPassword("postgres")
            .Build();

        await _container.StartAsync();
        ConnectionString = _container.GetConnectionString();

        using var context = CreateContext();
        await context.Database.MigrateAsync();
    }

    public async Task DisposeAsync()
    {
        if (_container is not null)
            await _container.DisposeAsync();
    }

    /// <summary>Creates a new <see cref="AppDbContext"/> bound to the running container, one connection per call.</summary>
    public AppDbContext CreateContext()
    {
        var options = new DbContextOptionsBuilder<AppDbContext>()
            .UseNpgsql(ConnectionString)
            .Options;
        return new AppDbContext(options);
    }

    /// <summary>Same as <see cref="CreateContext"/> but with <see cref="AuditInterceptor"/> wired in, exactly as `InfrastructureServiceRegistration` does, for tests that must exercise real auditing (`DEF-09` regression coverage).</summary>
    public AppDbContext CreateContextWithAuditing(ICurrentUser currentUser)
    {
        var options = new DbContextOptionsBuilder<AppDbContext>()
            .UseNpgsql(ConnectionString)
            .AddInterceptors(new AuditInterceptor(currentUser))
            .Options;
        return new AppDbContext(options);
    }
}

/// <summary>Minimal <see cref="ICurrentUser"/> stand-in for tests that need `AuditInterceptor` to resolve a user without the full DI/HTTP pipeline.</summary>
public sealed class FakeCurrentUser : ICurrentUser
{
    public string? UserId { get; init; } = Guid.NewGuid().ToString();
    public Guid? CenterId { get; init; }
    public string? UserName { get; init; } = "test-user";
    public bool IsAuthenticated { get; init; } = true;
    public bool IsServiceProvider { get; init; }
}

[CollectionDefinition("Postgres container")]
public class PostgresContainerCollection : ICollectionFixture<PostgresContainerFixture>;
