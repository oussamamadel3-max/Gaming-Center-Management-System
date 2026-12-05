using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace API.IntegrationTests;

/// <summary>
/// The auth policy allows 10 requests per minute per address. The 11th login is rejected with a body.
/// </summary>
[Collection("Api")]
public class AuthRateLimitTests
{
    private readonly ApiTestFixture _fixture;

    public AuthRateLimitTests(ApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    [Fact]
    public async Task EleventhLoginWithinAMinute_Returns429WithArabicBody()
    {
        using var client = _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });
        var body = new { userName = "nobody", password = "Wrong!Pass1" };

        for (var attempt = 0; attempt < 10; attempt++)
        {
            var allowed = await client.PostAsJsonAsync("/api/Auth/login", body);
            Assert.NotEqual(HttpStatusCode.TooManyRequests, allowed.StatusCode);
        }

        var limited = await client.PostAsJsonAsync("/api/Auth/login", body);
        Assert.Equal(HttpStatusCode.TooManyRequests, limited.StatusCode);
        using var document = JsonDocument.Parse(await limited.Content.ReadAsStringAsync());
        Assert.False(document.RootElement.GetProperty("success").GetBoolean());
        Assert.Equal("RATE_LIMITED", document.RootElement.GetProperty("code").GetString());
        Assert.Equal("تجاوزت الحد المسموح. أعد المحاولة بعد قليل.", document.RootElement.GetProperty("message").GetString());
    }
}
