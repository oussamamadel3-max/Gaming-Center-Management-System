using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Infrastructure.Persistence;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace API.IntegrationTests;

/// <summary>
/// TASK-036: tenant, role, and subscription checks against persisted PostgreSQL state.
/// </summary>
[Collection("Api")]
public class AccountIsolationTests
{
    private readonly ApiTestFixture _fixture;

    public AccountIsolationTests(ApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    private HttpClient CreateClient() => _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });

    [Fact]
    public async Task CustomerA_CannotReadOrWriteCustomerB_EvenWhenBodySuppliesCenterId()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var clientA = CreateClient();
        var customerA = await TestApiHelpers.CreateCustomerAsync(clientA, providerToken);
        clientA.UseBearer(customerA.AccessToken);

        using var clientB = CreateClient();
        var customerB = await TestApiHelpers.CreateCustomerAsync(clientB, providerToken);
        clientB.UseBearer(customerB.AccessToken);

        var deviceName = $"iso-{Guid.NewGuid():N}"[..12];
        var createResponse = await clientA.PostAsJsonAsync("/api/Devices", new
        {
            name = deviceName,
            deviceType = 1,
            indicativeHourlyRate = 4m,
            status = 1,
            centerId = customerB.CenterId
        });
        createResponse.EnsureSuccessStatusCode();
        var created = await createResponse.Content.ReadFromJsonAsync<ApiEnvelope<DeviceIdShape>>(TestApiHelpers.JsonOptions);
        var deviceId = created!.Data!.Id;

        var stored = await ReadDb(db => db.Devices.AsNoTracking().SingleAsync(d => d.Id == deviceId));
        Assert.Equal(customerA.CenterId, stored.CenterId);
        Assert.Equal(deviceName, stored.Name);

        var crossRead = await clientB.GetAsync($"/api/Devices/{deviceId}");
        Assert.Equal(HttpStatusCode.NotFound, crossRead.StatusCode);

        var crossWrite = await clientB.PutAsJsonAsync($"/api/Devices/{deviceId}", new
        {
            name = "stolen-name",
            deviceType = 1,
            indicativeHourlyRate = 9m
        });
        Assert.Equal(HttpStatusCode.NotFound, crossWrite.StatusCode);

        var after = await ReadDb(db => db.Devices.AsNoTracking().SingleAsync(d => d.Id == deviceId));
        Assert.Equal(deviceName, after.Name);
        Assert.Equal(customerA.CenterId, after.CenterId);
        Assert.Equal(4m, after.IndicativeHourlyRate);
    }

    [Fact]
    public async Task SystemOwner_IsRejectedOnOperationalEndpoints_AndAccountPayloadHasNoOperationalRows()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);
        providerClient.UseBearer(providerToken);

        foreach (var path in new[]
        {
            "/api/Devices",
            "/api/Sessions",
            "/api/Sales",
            "/api/Purchases",
            "/api/Expenses",
            "/api/Reports/profit",
            "/api/Dashboard"
        })
        {
            var response = await providerClient.GetAsync(path);
            Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        }

        using var setup = CreateClient();
        await TestApiHelpers.CreateCustomerAsync(setup, providerToken);

        var list = await providerClient.GetAsync("/api/Accounts");
        Assert.Equal(HttpStatusCode.OK, list.StatusCode);
        using var document = JsonDocument.Parse(await list.Content.ReadAsStringAsync());
        var allowed = new HashSet<string>(StringComparer.Ordinal) { "userId", "userName", "email", "subscriptionEndUtc" };
        foreach (var item in document.RootElement.GetProperty("data").GetProperty("items").EnumerateArray())
        {
            foreach (var property in item.EnumerateObject())
                Assert.Contains(property.Name, allowed);
        }
    }

    [Fact]
    public async Task DisabledAccount_CannotLogin_AndPreviousRefreshTokenIsRevoked()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var customerClient = CreateClient();
        var customer = await TestApiHelpers.CreateCustomerAsync(customerClient, providerToken);
        var before = await ReadDb(db => db.Centers.AsNoTracking().SingleAsync(c => c.Id == customer.CenterId));

        providerClient.UseBearer(providerToken);
        var disableRequest = new HttpRequestMessage(HttpMethod.Post, $"/api/Accounts/{customer.UserId}/disable");
        disableRequest.Headers.TryAddWithoutValidation("If-Match", before.UpdatedAt?.ToString("o") ?? "null");
        var disable = await providerClient.SendAsync(disableRequest);
        Assert.Equal(HttpStatusCode.OK, disable.StatusCode);
        var disabled = await disable.Content.ReadFromJsonAsync<ApiEnvelope<AccountDetailShape>>(TestApiHelpers.JsonOptions);

        var login = await customerClient.PostAsJsonAsync("/api/Auth/login", new { userName = customer.UserName, password = customer.Password });
        Assert.Equal(HttpStatusCode.Unauthorized, login.StatusCode);

        var refresh = await customerClient.PostAsJsonAsync("/api/Auth/refresh", new { refreshToken = customer.RefreshToken });
        Assert.Equal(HttpStatusCode.Unauthorized, refresh.StatusCode);

        var userActive = await ReadDb(db => db.Users.AsNoTracking().Where(u => u.Id == customer.UserId).Select(u => u.IsActive).SingleAsync());
        var center = await ReadDb(db => db.Centers.AsNoTracking().SingleAsync(c => c.Id == customer.CenterId));
        var tokens = await ReadDb(db => db.UserRefreshTokens.AsNoTracking().Where(t => t.UserId == customer.UserId).Select(t => t.IsRevoked).ToListAsync());
        Assert.False(userActive);
        Assert.False(center.IsActive);
        Assert.NotEmpty(tokens);
        Assert.All(tokens, Assert.True);
        Assert.Equal(before.SubscriptionStartUtc, center.SubscriptionStartUtc);
        Assert.Equal(before.SubscriptionEndUtc, center.SubscriptionEndUtc);

        var enableRequest = new HttpRequestMessage(HttpMethod.Post, $"/api/Accounts/{customer.UserId}/enable");
        enableRequest.Headers.TryAddWithoutValidation("If-Match", disabled!.Data!.UpdatedAt?.ToString("o") ?? "null");
        var enable = await providerClient.SendAsync(enableRequest);
        Assert.Equal(HttpStatusCode.OK, enable.StatusCode);
        var afterEnable = await ReadDb(db => db.Centers.AsNoTracking().SingleAsync(c => c.Id == customer.CenterId));
        Assert.True(afterEnable.IsActive);
        Assert.Equal(before.SubscriptionStartUtc, afterEnable.SubscriptionStartUtc);
        Assert.Equal(before.SubscriptionEndUtc, afterEnable.SubscriptionEndUtc);

        var staleRefresh = await customerClient.PostAsJsonAsync("/api/Auth/refresh", new { refreshToken = customer.RefreshToken });
        Assert.Equal(HttpStatusCode.Unauthorized, staleRefresh.StatusCode);

        var relogin = await customerClient.PostAsJsonAsync("/api/Auth/login", new { userName = customer.UserName, password = customer.Password });
        Assert.Equal(HttpStatusCode.OK, relogin.StatusCode);
    }

    [Fact]
    public async Task MissingOrExpiredSubscription_BlocksOperations_AndKeepsProfileAndPassword()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var missingClient = CreateClient();
        var missing = await TestApiHelpers.CreateCustomerAsync(missingClient, providerToken, openSubscription: false);
        missingClient.UseBearer(missing.AccessToken);

        var me = await missingClient.GetAsync("/api/Auth/me");
        Assert.Equal(HttpStatusCode.OK, me.StatusCode);
        var meBody = await me.Content.ReadFromJsonAsync<ApiEnvelope<AuthUserShape>>(TestApiHelpers.JsonOptions);
        Assert.False(meBody!.Data!.SubscriptionActive);

        var blocked = await missingClient.PostAsJsonAsync("/api/Devices", new
        {
            name = "should-not-exist",
            deviceType = 1,
            indicativeHourlyRate = 3m,
            status = 1
        });
        Assert.Equal(HttpStatusCode.Forbidden, blocked.StatusCode);
        var blockedBody = await blocked.Content.ReadFromJsonAsync<ApiEnvelope<object>>(TestApiHelpers.JsonOptions);
        Assert.Equal("SUBSCRIPTION_INACTIVE", blockedBody!.Code);
        var deviceCount = await ReadDb(db => db.Devices.CountAsync(d => d.CenterId == missing.CenterId));
        Assert.Equal(0, deviceCount);

        var hashBefore = await ReadDb(db => db.Users.AsNoTracking().Where(u => u.Id == missing.UserId).Select(u => u.PasswordHash).SingleAsync());
        var wrongPassword = await missingClient.PostAsJsonAsync("/api/Auth/change-password", new
        {
            currentPassword = "Wrong!Pass123",
            newPassword = "Other!Pass123",
            confirmPassword = "Other!Pass123"
        });
        Assert.Equal(HttpStatusCode.BadRequest, wrongPassword.StatusCode);
        var hashAfter = await ReadDb(db => db.Users.AsNoTracking().Where(u => u.Id == missing.UserId).Select(u => u.PasswordHash).SingleAsync());
        Assert.Equal(hashBefore, hashAfter);

        using var expiredClient = CreateClient();
        var expired = await TestApiHelpers.CreateCustomerAsync(expiredClient, providerToken, openSubscription: false);
        providerClient.UseBearer(providerToken);
        var setExpired = new HttpRequestMessage(HttpMethod.Put, $"/api/Accounts/{expired.UserId}/subscription")
        {
            Content = JsonContent.Create(new
            {
                subscriptionStartUtc = DateTimeOffset.UtcNow.AddDays(-3),
                subscriptionEndUtc = DateTimeOffset.UtcNow.AddDays(-1)
            })
        };
        setExpired.Headers.TryAddWithoutValidation("If-Match", "null");
        var setExpiredResponse = await providerClient.SendAsync(setExpired);
        setExpiredResponse.EnsureSuccessStatusCode();
        expiredClient.UseBearer(expired.AccessToken);

        var expiredMe = await expiredClient.GetAsync("/api/Auth/me");
        Assert.Equal(HttpStatusCode.OK, expiredMe.StatusCode);
        var expiredOps = await expiredClient.PostAsJsonAsync("/api/Devices", new
        {
            name = "expired-device",
            deviceType = 1,
            indicativeHourlyRate = 3m,
            status = 1
        });
        Assert.Equal(HttpStatusCode.Forbidden, expiredOps.StatusCode);
        var expiredBody = await expiredOps.Content.ReadFromJsonAsync<ApiEnvelope<object>>(TestApiHelpers.JsonOptions);
        Assert.Equal("SUBSCRIPTION_INACTIVE", expiredBody!.Code);
        var expiredDevices = await ReadDb(db => db.Devices.CountAsync(d => d.CenterId == expired.CenterId));
        Assert.Equal(0, expiredDevices);
    }

    private async Task<T> ReadDb<T>(Func<AppDbContext, Task<T>> query)
    {
        await using var scope = _fixture.Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        return await query(db);
    }

    private sealed class DeviceIdShape
    {
        public Guid Id { get; set; }
    }
}
