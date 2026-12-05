using Application.Common.Security;

namespace Application.Tests.Security;

public class EnvironmentBoundaryTests
{
    [Theory]
    [InlineData("Development", true)]
    [InlineData("development", true)]
    [InlineData("Testing", false)]
    [InlineData("Staging", false)]
    [InlineData("Production", false)]
    public void AllowsDemoSystemOwner_OnlyInDevelopment(string environmentName, bool allowed)
    {
        Assert.Equal(allowed, EnvironmentBoundary.AllowsDemoSystemOwner(environmentName));
    }

    [Fact]
    public void EnsureRemoteEnvironmentIsolated_RejectsDevelopmentDatabase()
    {
        var ex = Assert.Throws<InvalidOperationException>(() =>
            EnvironmentBoundary.EnsureRemoteEnvironmentIsolated(
                "Production",
                "Host=localhost;Database=gaming_center;Username=postgres",
                new string('k', 32)));

        Assert.Contains("gaming_center", ex.Message, StringComparison.Ordinal);
    }

    [Fact]
    public void EnsureRemoteEnvironmentIsolated_RejectsTestingDatabase()
    {
        Assert.Throws<InvalidOperationException>(() =>
            EnvironmentBoundary.EnsureRemoteEnvironmentIsolated(
                "Staging",
                "Host=localhost;Database=gaming_center_test;Username=postgres",
                new string('k', 32)));
    }

    [Fact]
    public void EnsureRemoteEnvironmentIsolated_RejectsMissingKeyOrDatabase()
    {
        Assert.Throws<InvalidOperationException>(() =>
            EnvironmentBoundary.EnsureRemoteEnvironmentIsolated("Production", "Host=localhost;Database=gaming_center_prod", "short"));

        Assert.Throws<InvalidOperationException>(() =>
            EnvironmentBoundary.EnsureRemoteEnvironmentIsolated("Staging", "Host=localhost;Username=postgres", new string('k', 32)));
    }

    [Fact]
    public void EnsureRemoteEnvironmentIsolated_AllowsDedicatedStageDatabase()
    {
        EnvironmentBoundary.EnsureRemoteEnvironmentIsolated(
            "Staging",
            "Host=localhost;Database=gaming_center_stage;Username=postgres",
            new string('k', 32));
    }

    [Fact]
    public void EnsureRemoteEnvironmentIsolated_SkipsDevelopment()
    {
        EnvironmentBoundary.EnsureRemoteEnvironmentIsolated("Development", "Host=localhost;Database=gaming_center", null);
    }
}
