using Microsoft.AspNetCore.Mvc.Testing;

namespace API.IntegrationTests;

public class SmokeTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _factory;

    public SmokeTests(WebApplicationFactory<Program> factory)
    {
        _factory = factory.WithWebHostBuilder(builder =>
        {
            builder.UseSetting("environment", "Testing");
        });
    }

    [Fact]
    public void WebApplicationFactory_Builds()
    {
        using var client = _factory.CreateClient();
        Assert.NotNull(client);
    }
}
