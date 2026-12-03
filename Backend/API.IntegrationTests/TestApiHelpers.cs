using System.Net.Http.Json;
using System.Text.Json;

namespace API.IntegrationTests;

/// <summary>Loosely-typed mirror of the `ApiResponse` envelope (`{ success, message/code, data/errors }`) every endpoint returns.</summary>
public sealed class ApiEnvelope<T>
{
    public bool Success { get; set; }
    public string? Message { get; set; }
    public string? Code { get; set; }
    public T? Data { get; set; }
}

public sealed class LoginResponseData
{
    public string AccessToken { get; set; } = string.Empty;
    public string RefreshToken { get; set; } = string.Empty;
    public DateTimeOffset AccessTokenExpiresAtUtc { get; set; }
}

public sealed class ProvisionCenterResponseData
{
    public Guid CenterId { get; set; }
    public string CenterName { get; set; } = string.Empty;
    public string OwnerUserId { get; set; } = string.Empty;
    public string OwnerUserName { get; set; } = string.Empty;
}

/// <summary>Helpers shared by the HTTP-contract tests: provisioning a fresh center+owner and logging in, exactly through the real endpoints (never by reaching into the DB directly).</summary>
public static class TestApiHelpers
{
    public static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    public static async Task<string> LoginAsServiceProviderAsync(HttpClient client)
    {
        var response = await client.PostAsJsonAsync("/api/Auth/login", new
        {
            userName = ApiTestFixture.ServiceProviderUserName,
            password = ApiTestFixture.ServiceProviderPassword
        });
        response.EnsureSuccessStatusCode();
        var envelope = await response.Content.ReadFromJsonAsync<ApiEnvelope<LoginResponseData>>(JsonOptions);
        return envelope!.Data!.AccessToken;
    }

    /// <summary>Provisions a brand-new center + `CenterOwner` via the real `POST /api/Centers/provision` endpoint, then logs the owner in and returns their bearer token and center id.</summary>
    public static async Task<(string AccessToken, Guid CenterId, string OwnerUserName)> ProvisionCenterAndLoginOwnerAsync(
        HttpClient anonymousClient,
        string serviceProviderToken)
    {
        var suffix = Guid.NewGuid().ToString("N")[..8];
        var ownerUserName = $"owner_{suffix}";
        const string ownerPassword = "Owner!Pass123";

        var provisionRequest = new HttpRequestMessage(HttpMethod.Post, "/api/Centers/provision")
        {
            Content = JsonContent.Create(new
            {
                centerName = $"Test Center {suffix}",
                ownerUserName,
                ownerPassword,
                ownerFullName = "Test Owner",
                ownerEmail = (string?)null
            })
        };
        provisionRequest.Headers.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", serviceProviderToken);

        var provisionResponse = await anonymousClient.SendAsync(provisionRequest);
        provisionResponse.EnsureSuccessStatusCode();
        var provisionEnvelope = await provisionResponse.Content.ReadFromJsonAsync<ApiEnvelope<ProvisionCenterResponseData>>(JsonOptions);
        var centerId = provisionEnvelope!.Data!.CenterId;

        var loginResponse = await anonymousClient.PostAsJsonAsync("/api/Auth/login", new { userName = ownerUserName, password = ownerPassword });
        loginResponse.EnsureSuccessStatusCode();
        var loginEnvelope = await loginResponse.Content.ReadFromJsonAsync<ApiEnvelope<LoginResponseData>>(JsonOptions);

        return (loginEnvelope!.Data!.AccessToken, centerId, ownerUserName);
    }

    public static void UseBearer(this HttpClient client, string accessToken)
        => client.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", accessToken);

    public static string? ExtractCookieValue(this HttpResponseMessage response, string cookieName)
    {
        if (!response.Headers.TryGetValues("Set-Cookie", out var cookies))
            return null;

        foreach (var cookie in cookies)
        {
            var firstPart = cookie.Split(';')[0];
            var parts = firstPart.Split('=', 2);
            if (parts.Length == 2 && parts[0].Trim().Equals(cookieName, StringComparison.OrdinalIgnoreCase))
                return parts[1].Trim();
        }

        return null;
    }
}
