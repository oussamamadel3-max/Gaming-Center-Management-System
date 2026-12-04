using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace API.IntegrationTests;

/// <summary>
/// Regression coverage for <c>DEF-10</c>: <c>GamingSessionService.EndAsync</c> used to throw
/// <see cref="InvalidOperationException"/> ("The instance of entity type 'Device' cannot be
/// tracked because another instance with the same key value... is already being tracked") on
/// every <c>POST /api/Sessions/{id}/end</c> call. Root cause: the session is loaded with
/// <c>.Include(s =&gt; s.Device)</c> while the service also loads a second <c>Device</c> instance
/// by id; calling <c>Update(session)</c> walked the reachable graph and tried to attach the
/// stale navigation, conflicting with the independently-tracked device. Fixed by nulling
/// <c>session.Device</c> before <c>Update</c>. Only a real <c>AppDbContext</c> reproduces this
/// (mocked-repository unit tests never exercise EF's identity map).
/// </summary>
[Collection("Api")]
public class SessionEndRegressionTests
{
    private readonly ApiTestFixture _fixture;

    public SessionEndRegressionTests(ApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    private HttpClient CreateClient() =>
        _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });

    [Fact]
    public async Task EndSession_WithEagerLoadedDeviceNavigation_SucceedsWithoutChangeTrackerConflict_Def10()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var ownerClient = CreateClient();
        var (ownerToken, _, _) = await TestApiHelpers.ProvisionCenterAndLoginOwnerAsync(ownerClient, providerToken);
        ownerClient.UseBearer(ownerToken);

        var createDevice = await ownerClient.PostAsJsonAsync("/api/Devices", new
        {
            name = $"DEF10-{Guid.NewGuid():N}"[..12],
            deviceType = 1,
            indicativeHourlyRate = 5m,
            status = 1
        });
        createDevice.EnsureSuccessStatusCode();
        var deviceEnvelope = await createDevice.Content.ReadFromJsonAsync<ApiEnvelope<IdShape>>(TestApiHelpers.JsonOptions);
        var deviceId = deviceEnvelope!.Data!.Id;

        var startResponse = await ownerClient.PostAsJsonAsync($"/api/Sessions/start/{deviceId}", new { });
        startResponse.EnsureSuccessStatusCode();
        var startEnvelope = await startResponse.Content.ReadFromJsonAsync<ApiEnvelope<StartShape>>(TestApiHelpers.JsonOptions);
        var sessionId = startEnvelope!.Data!.SessionId;
        Assert.NotEqual(Guid.Empty, sessionId);

        // This is the exact call that threw HTTP 500 before DEF-10's fix.
        var endResponse = await ownerClient.PostAsJsonAsync($"/api/Sessions/{sessionId}/end", new
        {
            manualPlayCost = 4.50m
        });

        Assert.Equal(HttpStatusCode.OK, endResponse.StatusCode);
        var endEnvelope = await endResponse.Content.ReadFromJsonAsync<ApiEnvelope<EndShape>>(TestApiHelpers.JsonOptions);
        Assert.True(endEnvelope!.Success);
        Assert.Equal(sessionId, endEnvelope.Data!.Id);
        Assert.Equal(2, endEnvelope.Data.Status); // SessionStatus.Completed
        Assert.Equal(4.50m, endEnvelope.Data.ManualPlayCost);
        Assert.NotNull(endEnvelope.Data.EndTimeUtc);

        var deviceAfter = await ownerClient.GetAsync($"/api/Devices/{deviceId}");
        deviceAfter.EnsureSuccessStatusCode();
        using var deviceDoc = JsonDocument.Parse(await deviceAfter.Content.ReadAsStringAsync());
        var status = deviceDoc.RootElement.GetProperty("data").GetProperty("status").GetInt32();
        Assert.Equal(1, status); // DeviceStatus.Available
    }

    private sealed class IdShape
    {
        public Guid Id { get; set; }
    }

    private sealed class StartShape
    {
        public Guid SessionId { get; set; }
    }

    private sealed class EndShape
    {
        public Guid Id { get; set; }
        public int Status { get; set; }
        public decimal ManualPlayCost { get; set; }
        public DateTimeOffset? EndTimeUtc { get; set; }
    }
}
