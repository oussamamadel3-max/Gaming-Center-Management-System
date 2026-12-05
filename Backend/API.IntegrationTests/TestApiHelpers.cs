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
    public AuthUserShape? User { get; set; }
}

public sealed class ProvisionCenterResponseData
{
    public Guid CenterId { get; set; }
    public string CenterName { get; set; } = string.Empty;
    public string OwnerUserId { get; set; } = string.Empty;
    public string OwnerUserName { get; set; } = string.Empty;
}

public sealed class AuthUserShape
{
    public string Id { get; set; } = string.Empty;
    public Guid? CenterId { get; set; }
    public bool SubscriptionActive { get; set; }
    public DateTimeOffset? SubscriptionStartUtc { get; set; }
    public DateTimeOffset? SubscriptionEndUtc { get; set; }
}

public sealed class AccountDetailShape
{
    public string UserId { get; set; } = string.Empty;
    public string UserName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public bool IsActive { get; set; }
    public DateTimeOffset? SubscriptionStartUtc { get; set; }
    public DateTimeOffset? SubscriptionEndUtc { get; set; }
    public DateTimeOffset? UpdatedAt { get; set; }
}

/// <summary>A customer created through <c>POST /api/Accounts</c> and logged in.</summary>
public sealed class TestCustomerSession
{
    public string AccessToken { get; init; } = string.Empty;
    public string RefreshToken { get; init; } = string.Empty;
    public Guid CenterId { get; init; }
    public string UserId { get; init; } = string.Empty;
    public string UserName { get; init; } = string.Empty;
    public string Password { get; init; } = string.Empty;
    public string Email { get; init; } = string.Empty;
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

    /// <summary>
    /// Creates a customer through <c>POST /api/Accounts</c>, optionally opens a one-year subscription,
    /// then logs the customer in.
    /// </summary>
    public static async Task<TestCustomerSession> CreateCustomerAsync(
        HttpClient anonymousClient,
        string serviceProviderToken,
        bool openSubscription = true)
    {
        var suffix = Guid.NewGuid().ToString("N")[..8];
        var ownerUserName = $"owner_{suffix}";
        const string ownerPassword = "Owner!Pass123";
        var email = $"{ownerUserName}@example.test";

        var createRequest = new HttpRequestMessage(HttpMethod.Post, "/api/Accounts")
        {
            Content = JsonContent.Create(new
            {
                userName = ownerUserName,
                password = ownerPassword,
                email
            })
        };
        createRequest.Headers.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", serviceProviderToken);
        createRequest.Headers.TryAddWithoutValidation("Idempotency-Key", Guid.NewGuid().ToString("N"));

        var createResponse = await anonymousClient.SendAsync(createRequest);
        createResponse.EnsureSuccessStatusCode();
        var created = await createResponse.Content.ReadFromJsonAsync<ApiEnvelope<AccountDetailShape>>(JsonOptions);
        var userId = created!.Data!.UserId;

        if (openSubscription)
        {
            var subscriptionRequest = new HttpRequestMessage(HttpMethod.Put, $"/api/Accounts/{userId}/subscription")
            {
                Content = JsonContent.Create(new
                {
                    subscriptionStartUtc = DateTimeOffset.UtcNow.AddDays(-1),
                    subscriptionEndUtc = DateTimeOffset.UtcNow.AddYears(1)
                })
            };
            subscriptionRequest.Headers.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", serviceProviderToken);
            subscriptionRequest.Headers.TryAddWithoutValidation("If-Match", "null");
            var subscriptionResponse = await anonymousClient.SendAsync(subscriptionRequest);
            subscriptionResponse.EnsureSuccessStatusCode();
        }

        var loginResponse = await anonymousClient.PostAsJsonAsync("/api/Auth/login", new { userName = ownerUserName, password = ownerPassword });
        loginResponse.EnsureSuccessStatusCode();
        var loginEnvelope = await loginResponse.Content.ReadFromJsonAsync<ApiEnvelope<LoginResponseData>>(JsonOptions);
        var login = loginEnvelope!.Data!;

        return new TestCustomerSession
        {
            AccessToken = login.AccessToken,
            RefreshToken = login.RefreshToken,
            CenterId = login.User?.CenterId ?? throw new InvalidOperationException("Customer login did not return a center id."),
            UserId = userId,
            UserName = ownerUserName,
            Password = ownerPassword,
            Email = email
        };
    }

    /// <summary>Creates a customer with an open subscription and logs them in.</summary>
    public static async Task<(string AccessToken, Guid CenterId, string OwnerUserName)> ProvisionCenterAndLoginOwnerAsync(
        HttpClient anonymousClient,
        string serviceProviderToken)
    {
        var session = await CreateCustomerAsync(anonymousClient, serviceProviderToken, openSubscription: true);
        return (session.AccessToken, session.CenterId, session.UserName);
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
