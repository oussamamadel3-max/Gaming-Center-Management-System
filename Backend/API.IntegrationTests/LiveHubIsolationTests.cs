using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using Infrastructure.Persistence;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace API.IntegrationTests;

/// <summary>
/// NFR-016: a center receives only its own live events, and owner events carry no financial fields.
/// Uses the JSON long-polling protocol so the bearer token stays in the Authorization header.
/// </summary>
[Collection("Api")]
public class LiveHubIsolationTests
{
    private readonly ApiTestFixture _fixture;

    public LiveHubIsolationTests(ApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    private HttpClient CreateClient() => _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });

    [Fact]
    public async Task CenterB_DoesNotReceiveCenterA_AndOwnerEventHasNoFinancialFields()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);

        using var clientA = CreateClient();
        var customerA = await TestApiHelpers.CreateCustomerAsync(clientA, providerToken);
        using var clientB = CreateClient();
        var customerB = await TestApiHelpers.CreateCustomerAsync(clientB, providerToken);

        await using var hubA = await LivePollClient.ConnectAsync(CreateClient(), customerA.AccessToken);
        await using var hubB = await LivePollClient.ConnectAsync(CreateClient(), customerB.AccessToken);
        await using var hubOwner = await LivePollClient.ConnectAsync(CreateClient(), providerToken);

        clientA.UseBearer(customerA.AccessToken);
        var deviceName = $"live-{Guid.NewGuid():N}"[..12];
        var created = await clientA.PostAsJsonAsync("/api/Devices", new
        {
            name = deviceName,
            deviceType = 1,
            indicativeHourlyRate = 3m,
            status = 1
        });
        created.EnsureSuccessStatusCode();

        var centerA = await hubA.WaitForAsync("StoreDataUpdated");
        await Task.Delay(400);
        Assert.DoesNotContain("StoreDataUpdated", hubB.Raw, StringComparison.Ordinal);
        Assert.Contains("devices", centerA, StringComparison.Ordinal);
        Assert.DoesNotContain("amount", centerA, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("price", centerA, StringComparison.OrdinalIgnoreCase);

        var before = await ReadDb(db => db.Centers.AsNoTracking().SingleAsync(c => c.Id == customerA.CenterId));
        providerClient.UseBearer(providerToken);
        var disable = new HttpRequestMessage(HttpMethod.Post, $"/api/Accounts/{customerA.UserId}/disable");
        disable.Headers.TryAddWithoutValidation("If-Match", before.UpdatedAt?.ToString("o") ?? "null");
        var disableResponse = await providerClient.SendAsync(disable);
        Assert.Equal(HttpStatusCode.OK, disableResponse.StatusCode);

        var ownerEvent = await hubOwner.WaitForAsync("AccountSuspended");
        await Task.Delay(400);
        Assert.DoesNotContain("AccountSuspended", hubB.Raw, StringComparison.Ordinal);
        Assert.Contains(customerA.UserId, ownerEvent, StringComparison.Ordinal);
        Assert.DoesNotContain("amount", ownerEvent, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("subscription", ownerEvent, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("revenue", ownerEvent, StringComparison.OrdinalIgnoreCase);

        using var document = JsonDocument.Parse(ExtractInvocationArgument(ownerEvent, "AccountSuspended"));
        Assert.Equal(customerA.UserId, document.RootElement.GetProperty("userId").GetString());
        Assert.Single(document.RootElement.EnumerateObject());
    }

    private static string ExtractInvocationArgument(string raw, string target)
    {
        foreach (var frame in raw.Split('\u001e', StringSplitOptions.RemoveEmptyEntries))
        {
            var start = frame.IndexOf('{');
            if (start < 0 || !frame.Contains(target, StringComparison.Ordinal))
                continue;

            using var document = JsonDocument.Parse(frame[start..]);
            if (document.RootElement.TryGetProperty("arguments", out var arguments) && arguments.GetArrayLength() > 0)
                return arguments[0].GetRawText();
        }

        throw new InvalidOperationException($"Payload for {target} was not found.");
    }

    private async Task<T> ReadDb<T>(Func<AppDbContext, Task<T>> query)
    {
        await using var scope = _fixture.Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        return await query(db);
    }

    /// <summary>Minimal SignalR JSON client. The token is sent only as a header.</summary>
    private sealed class LivePollClient : IAsyncDisposable
    {
        private readonly HttpClient _http;
        private readonly string _token;
        private readonly object _gate = new();
        private readonly StringBuilder _raw = new();
        private readonly CancellationTokenSource _stop = new();
        private readonly Task _poll;

        private LivePollClient(HttpClient http, string token, string connectionToken)
        {
            _http = http;
            _token = token;
            _poll = PollAsync(connectionToken, _stop.Token);
        }

        public string Raw
        {
            get
            {
                lock (_gate)
                    return _raw.ToString();
            }
        }

        public static async Task<LivePollClient> ConnectAsync(HttpClient http, string accessToken)
        {
            var negotiate = new HttpRequestMessage(HttpMethod.Post, "/hubs/live/negotiate?negotiateVersion=1");
            negotiate.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);
            var negotiated = await http.SendAsync(negotiate);
            negotiated.EnsureSuccessStatusCode();
            using var document = JsonDocument.Parse(await negotiated.Content.ReadAsStringAsync());
            var connectionToken = document.RootElement.GetProperty("connectionToken").GetString()
                ?? throw new InvalidOperationException("Negotiate did not return a connection token.");

            var handshake = new HttpRequestMessage(HttpMethod.Post, $"/hubs/live?id={Uri.EscapeDataString(connectionToken)}")
            {
                Content = new StringContent("{\"protocol\":\"json\",\"version\":1}\u001e", Encoding.UTF8, "text/plain")
            };
            handshake.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);
            var started = await http.SendAsync(handshake);
            started.EnsureSuccessStatusCode();

            var client = new LivePollClient(http, accessToken, connectionToken);
            var handshakeBody = await started.Content.ReadAsStringAsync();
            lock (client._gate)
                client._raw.Append(handshakeBody);
            return client;
        }

        public async Task<string> WaitForAsync(string target)
        {
            var deadline = DateTime.UtcNow.AddSeconds(8);
            while (DateTime.UtcNow < deadline)
            {
                var raw = Raw;
                if (raw.Contains(target, StringComparison.Ordinal))
                    return raw;

                await Task.Delay(50);
            }

            throw new TimeoutException($"Timed out waiting for {target}. Received: {Raw}");
        }

        private async Task PollAsync(string connectionToken, CancellationToken cancellationToken)
        {
            var url = $"/hubs/live?id={Uri.EscapeDataString(connectionToken)}";
            while (!cancellationToken.IsCancellationRequested)
            {
                try
                {
                    var poll = new HttpRequestMessage(HttpMethod.Get, url);
                    poll.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _token);
                    using var response = await _http.SendAsync(poll, cancellationToken);
                    var body = await response.Content.ReadAsStringAsync(cancellationToken);
                    if (!string.IsNullOrEmpty(body))
                    {
                        lock (_gate)
                            _raw.Append(body);
                    }

                    if (!response.IsSuccessStatusCode)
                        return;
                }
                catch (OperationCanceledException)
                {
                    return;
                }
                catch (Exception ex)
                {
                    lock (_gate)
                        _raw.Append($"\nPOLL-ERROR {ex.GetType().Name} {ex.Message}");
                    return;
                }
            }
        }

        public async ValueTask DisposeAsync()
        {
            _stop.Cancel();
            try
            {
                await _poll;
            }
            catch (OperationCanceledException)
            {
            }

            _http.Dispose();
            _stop.Dispose();
        }
    }
}
