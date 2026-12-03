using System.Net;
using System.Net.Http.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace API.IntegrationTests;

/// <summary>
/// `TASK-011`: real end-to-end HTTP-contract tests against the live API (Testing environment,
/// real PostgreSQL `gaming_center_test` database) — login, Bearer-token use on a protected
/// endpoint, `401` with no token, `403` for a missing permission, tenant-isolation `404` across
/// centers, and `422` for a validation failure, per `AGENTS.md` §6.4 and `DEVELOPMENT_TASKS.md`
/// `TASK-011`'s scope.
/// </summary>
[Collection("Api")]
public class AuthAndContractTests
{
    private readonly ApiTestFixture _fixture;

    public AuthAndContractTests(ApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    private HttpClient CreateClient() => _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });

    [Fact]
    public async Task Login_ValidOwnerCredentials_ReturnsAccessTokenAndUser()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var ownerClient = CreateClient();
        var (ownerToken, centerId, ownerUserName) =
            await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(ownerClient, providerToken);

        Assert.False(string.IsNullOrWhiteSpace(ownerToken));
        Assert.NotEqual(Guid.Empty, centerId);
        Assert.StartsWith("owner_", ownerUserName);
    }

    [Fact]
    public async Task Login_WrongPassword_Returns401Unauthorized()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var setupClient = CreateClient();
        var (_, _, ownerUserName) = await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(setupClient, providerToken);

        using var client = CreateClient();
        var response = await client.PostAsJsonAsync("/api/Auth/login", new { userName = ownerUserName, password = "WrongPassword!1" });

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task ProtectedEndpoint_NoToken_Returns401Unauthorized()
    {
        using var client = CreateClient();
        var response = await client.GetAsync("/api/Devices");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task ProtectedEndpoint_BearerTokenOnly_NoCookies_Succeeds()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var ownerClient = CreateClient();
        var (ownerToken, _, _) = await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(ownerClient, providerToken);

        using var bearerOnlyClient = CreateClient();
        bearerOnlyClient.UseBearer(ownerToken);

        var response = await bearerOnlyClient.GetAsync("/api/Devices");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var envelope = await response.Content.ReadFromJsonAsync<ApiEnvelope<List<object>>>(TestApiHelpers.JsonOptions);
        Assert.True(envelope!.Success);
    }

    [Fact]
    public async Task CreateDevice_EmptyName_Returns422ValidationError()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var ownerClient = CreateClient();
        var (ownerToken, _, _) = await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(ownerClient, providerToken);
        ownerClient.UseBearer(ownerToken);

        var response = await ownerClient.PostAsJsonAsync("/api/Devices", new
        {
            name = "",
            deviceType = 1,
            indicativeHourlyRate = 5m,
            status = 1
        });

        Assert.Equal(HttpStatusCode.UnprocessableEntity, response.StatusCode);
        var envelope = await response.Content.ReadFromJsonAsync<ApiEnvelope<object>>(TestApiHelpers.JsonOptions);
        Assert.False(envelope!.Success);
        Assert.Equal("VALIDATION_ERROR", envelope.Code);
    }

    [Fact]
    public async Task Provision_WithCenterOwnerToken_Returns403Forbidden_MissingServiceProviderPermission()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var ownerClient = CreateClient();
        var (ownerToken, _, _) = await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(ownerClient, providerToken);
        ownerClient.UseBearer(ownerToken);

        var response = await ownerClient.PostAsJsonAsync("/api/Centers/provision", new
        {
            centerName = "Should Not Be Created",
            ownerUserName = $"blocked_{Guid.NewGuid():N}"[..20],
            ownerPassword = "Blocked!Pass123",
            ownerFullName = "Blocked Owner",
            ownerEmail = (string?)null
        });

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task Devices_CrossCenterAccess_Returns404_NotLeakingOtherCentersData()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var ownerAClient = CreateClient();
        var (ownerAToken, _, _) = await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(ownerAClient, providerToken);
        ownerAClient.UseBearer(ownerAToken);

        using var ownerBClient = CreateClient();
        var (ownerBToken, _, _) = await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(ownerBClient, providerToken);
        ownerBClient.UseBearer(ownerBToken);

        var createResponse = await ownerAClient.PostAsJsonAsync("/api/Devices", new
        {
            name = $"PS5-{Guid.NewGuid():N}"[..12],
            deviceType = 1,
            indicativeHourlyRate = 5m,
            status = 1
        });
        createResponse.EnsureSuccessStatusCode();
        var created = await createResponse.Content.ReadFromJsonAsync<ApiEnvelope<DeviceDtoShape>>(TestApiHelpers.JsonOptions);
        var deviceId = created!.Data!.Id;

        var ownCenterResponse = await ownerAClient.GetAsync($"/api/Devices/{deviceId}");
        Assert.Equal(HttpStatusCode.OK, ownCenterResponse.StatusCode);

        var crossCenterResponse = await ownerBClient.GetAsync($"/api/Devices/{deviceId}");
        Assert.Equal(HttpStatusCode.NotFound, crossCenterResponse.StatusCode);
    }

    private sealed class DeviceDtoShape
    {
        public Guid Id { get; set; }
    }
}
