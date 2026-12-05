using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace API.IntegrationTests;

/// <summary>
/// After FR-034 succeeds, every refresh token for that user is revoked so other sessions cannot renew.
/// </summary>
[Collection("Api")]
public class PasswordChangeRevokesSessionsTests
{
    private readonly ApiTestFixture _fixture;

    public PasswordChangeRevokesSessionsTests(ApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    private HttpClient CreateClient() =>
        _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });

    [Fact]
    public async Task ChangePassword_RevokesExistingRefreshToken()
    {
        using var client = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(client);
        var customer = await TestApiHelpers.CreateCustomerAsync(client, providerToken);
        var oldRefresh = customer.RefreshToken;

        client.UseBearer(customer.AccessToken);
        const string newPassword = "Owner!Pass456";
        var changed = await client.PostAsJsonAsync("/api/Auth/change-password", new
        {
            currentPassword = customer.Password,
            newPassword,
            confirmPassword = newPassword
        });
        Assert.Equal(HttpStatusCode.OK, changed.StatusCode);

        using var refreshClient = CreateClient();
        var refresh = await refreshClient.PostAsJsonAsync("/api/Auth/refresh", new { refreshToken = oldRefresh });
        Assert.Equal(HttpStatusCode.Unauthorized, refresh.StatusCode);

        var loginAgain = await refreshClient.PostAsJsonAsync("/api/Auth/login", new
        {
            userName = customer.UserName,
            password = newPassword
        });
        Assert.Equal(HttpStatusCode.OK, loginAgain.StatusCode);
    }
}
