using System.Net;
using System.Net.Http.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace API.IntegrationTests;

/// <summary>
/// `TASK-011` (CSRF/Bearer coverage): with CSRF validation actually enforced (`Auth:DisableCsrfValidation=false`),
/// proves the `DEF-01` resolution end-to-end: a cookie-authenticated write without the
/// `X-CSRF-TOKEN` header is rejected, the same write with the matching header succeeds, and a
/// Bearer-only write (the Flutter/mobile model, no cookies at all) succeeds without any CSRF
/// header since it is not a CSRF vector.
/// </summary>
[Collection("Api CSRF-enforced")]
public class CsrfContractTests
{
    private readonly CsrfEnforcedApiTestFixture _fixture;

    public CsrfContractTests(CsrfEnforcedApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    private HttpClient CreateBearerOnlyClient() => _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });

    // `SetAuthCookies` marks the auth/CSRF cookies `Secure` outside Development, so the client's
    // base address must be https:// or .NET's cookie handling silently drops them on resend even
    // though TestServer never performs a real TLS handshake.
    private HttpClient CreateCookieClient() => _fixture.CreateClient(new WebApplicationFactoryClientOptions
    {
        HandleCookies = true,
        BaseAddress = new Uri("https://localhost")
    });

    private async Task<(string AccessToken, Guid CenterId)> ProvisionOwnerAsync()
    {
        using var providerClient = CreateBearerOnlyClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var setupClient = CreateBearerOnlyClient();
        var (ownerToken, centerId, ownerUserName) = await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(setupClient, providerToken);
        _lastOwnerUserName = ownerUserName;
        return (ownerToken, centerId);
    }

    private string _lastOwnerUserName = string.Empty;
    private const string OwnerPassword = "Owner!Pass123";

    [Fact]
    public async Task CookieAuthenticatedWrite_WithoutCsrfHeader_Returns403CsrfMissing()
    {
        await ProvisionOwnerAsync();

        using var cookieClient = CreateCookieClient();
        var loginResponse = await cookieClient.PostAsJsonAsync("/api/Auth/login", new { userName = _lastOwnerUserName, password = OwnerPassword });
        loginResponse.EnsureSuccessStatusCode();

        var createResponse = await cookieClient.PostAsJsonAsync("/api/Devices", new
        {
            name = $"PS5-{Guid.NewGuid():N}"[..12],
            deviceType = 1,
            indicativeHourlyRate = 5m,
            status = 1
        });

        Assert.Equal(HttpStatusCode.Forbidden, createResponse.StatusCode);
        var envelope = await createResponse.Content.ReadFromJsonAsync<ApiEnvelope<object>>(TestApiHelpers.JsonOptions);
        Assert.Equal("CSRF_MISSING", envelope!.Code);
    }

    [Fact]
    public async Task CookieAuthenticatedWrite_WithMatchingCsrfHeader_Succeeds()
    {
        await ProvisionOwnerAsync();

        using var cookieClient = CreateCookieClient();
        var loginResponse = await cookieClient.PostAsJsonAsync("/api/Auth/login", new { userName = _lastOwnerUserName, password = OwnerPassword });
        loginResponse.EnsureSuccessStatusCode();
        // The Set-Cookie header carries the percent-encoded form; a real browser's JS would read
        // the decoded value via `document.cookie` before echoing it in the header, so decode here too.
        var csrfToken = Uri.UnescapeDataString(loginResponse.ExtractCookieValue("csrf_token") ?? string.Empty);
        Assert.False(string.IsNullOrWhiteSpace(csrfToken));

        var request = new HttpRequestMessage(HttpMethod.Post, "/api/Devices")
        {
            Content = JsonContent.Create(new
            {
                name = $"PS5-{Guid.NewGuid():N}"[..12],
                deviceType = 1,
                indicativeHourlyRate = 5m,
                status = 1
            })
        };
        request.Headers.Add("X-CSRF-TOKEN", csrfToken);

        var createResponse = await cookieClient.SendAsync(request);

        Assert.Equal(HttpStatusCode.Created, createResponse.StatusCode);
    }

    [Fact]
    public async Task BearerOnlyWrite_NoCookiesAtAll_SucceedsWithoutCsrfHeader()
    {
        var (ownerToken, _) = await ProvisionOwnerAsync();

        using var bearerOnlyClient = CreateBearerOnlyClient();
        bearerOnlyClient.UseBearer(ownerToken);

        var createResponse = await bearerOnlyClient.PostAsJsonAsync("/api/Devices", new
        {
            name = $"PS5-{Guid.NewGuid():N}"[..12],
            deviceType = 1,
            indicativeHourlyRate = 5m,
            status = 1
        });

        Assert.Equal(HttpStatusCode.Created, createResponse.StatusCode);
    }
}
