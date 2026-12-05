using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Infrastructure.Persistence;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace API.IntegrationTests;

/// <summary>
/// NFR-014: one stored sale for a repeated key, 409 when the body changes, and one winning subscription window.
/// </summary>
[Collection("Api")]
public class IdempotencyAndConcurrencyTests
{
    private readonly ApiTestFixture _fixture;

    public IdempotencyAndConcurrencyTests(ApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    private HttpClient CreateClient() => _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });

    [Fact]
    public async Task RepeatedSale_SameKeyAndBody_PersistsOneRow()
    {
        using var client = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(client);
        var customer = await TestApiHelpers.CreateCustomerAsync(client, providerToken);
        client.UseBearer(customer.AccessToken);

        var key = Guid.NewGuid().ToString("N");
        var body = SaleBody("cola", 2.50m);
        var first = await PostSaleAsync(client, key, body);
        var second = await PostSaleAsync(client, key, body);

        Assert.Equal(HttpStatusCode.Created, first.StatusCode);
        Assert.Equal(HttpStatusCode.Created, second.StatusCode);

        var firstId = await ReadSaleIdAsync(first);
        var secondId = await ReadSaleIdAsync(second);
        Assert.Equal(firstId, secondId);

        var count = await ReadDb(db => db.Sales.CountAsync(s => s.CenterId == customer.CenterId && s.Id == firstId));
        Assert.Equal(1, count);
    }

    [Fact]
    public async Task RepeatedSale_SameKeyDifferentBody_Returns409AndKeepsOneRow()
    {
        using var client = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(client);
        var customer = await TestApiHelpers.CreateCustomerAsync(client, providerToken);
        client.UseBearer(customer.AccessToken);

        var key = Guid.NewGuid().ToString("N");
        var first = await PostSaleAsync(client, key, SaleBody("cola", 2.50m));
        var conflict = await PostSaleAsync(client, key, SaleBody("cola", 9.00m));

        Assert.Equal(HttpStatusCode.Created, first.StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, conflict.StatusCode);
        var conflictBody = await conflict.Content.ReadFromJsonAsync<ApiEnvelope<object>>(TestApiHelpers.JsonOptions);
        Assert.Equal("IDEMPOTENCY_MISMATCH", conflictBody!.Code);

        var saleId = await ReadSaleIdAsync(first);
        var count = await ReadDb(db => db.Sales.CountAsync(s => s.CenterId == customer.CenterId && s.Id == saleId));
        Assert.Equal(1, count);
    }

    [Fact]
    public async Task SaleWithoutIdempotencyKey_Returns400()
    {
        using var client = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(client);
        var customer = await TestApiHelpers.CreateCustomerAsync(client, providerToken);
        client.UseBearer(customer.AccessToken);

        var response = await client.PostAsJsonAsync("/api/Sales", SaleBody("water", 1m));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task TwoSubscriptionUpdates_KeepTheWinningWindow()
    {
        using var providerClient = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(providerClient);
        using var customerClient = CreateClient();
        var customer = await TestApiHelpers.CreateCustomerAsync(customerClient, providerToken, openSubscription: false);
        using var writerA = CreateClient();
        using var writerB = CreateClient();
        writerA.UseBearer(providerToken);
        writerB.UseBearer(providerToken);

        var startA = new DateTimeOffset(2026, 1, 1, 0, 0, 0, TimeSpan.Zero);
        var endA = new DateTimeOffset(2026, 6, 1, 0, 0, 0, TimeSpan.Zero);
        var startB = new DateTimeOffset(2026, 2, 1, 0, 0, 0, TimeSpan.Zero);
        var endB = new DateTimeOffset(2026, 8, 1, 0, 0, 0, TimeSpan.Zero);

        var first = PutSubscriptionAsync(writerA, customer.UserId, startA, endA);
        var second = PutSubscriptionAsync(writerB, customer.UserId, startB, endB);
        var responses = await Task.WhenAll(first, second);

        Assert.Equal(1, responses.Count(r => r.StatusCode == HttpStatusCode.OK));
        var loser = Assert.Single(responses, r => r.StatusCode == HttpStatusCode.Conflict);
        var loserBody = await loser.Content.ReadFromJsonAsync<ApiEnvelope<object>>(TestApiHelpers.JsonOptions);
        Assert.Equal("CONCURRENCY_CONFLICT", loserBody!.Code);

        var center = await ReadDb(db => db.Centers.AsNoTracking().SingleAsync(c => c.Id == customer.CenterId));
        var winnerIsA = center.SubscriptionEndUtc == endA;
        var winnerIsB = center.SubscriptionEndUtc == endB;
        Assert.True(winnerIsA || winnerIsB);
        Assert.Equal(winnerIsA ? startA : startB, center.SubscriptionStartUtc);
    }

    private static object SaleBody(string itemName, decimal unitPrice) => new
    {
        items = new[]
        {
            new { itemName, category = 1, quantity = 1, unitPrice }
        }
    };

    private static Task<HttpResponseMessage> PostSaleAsync(HttpClient client, string key, object body)
    {
        var request = new HttpRequestMessage(HttpMethod.Post, "/api/Sales")
        {
            Content = JsonContent.Create(body)
        };
        request.Headers.TryAddWithoutValidation("Idempotency-Key", key);
        return client.SendAsync(request);
    }

    private static Task<HttpResponseMessage> PutSubscriptionAsync(
        HttpClient client,
        string userId,
        DateTimeOffset start,
        DateTimeOffset end)
    {
        var request = new HttpRequestMessage(HttpMethod.Put, $"/api/Accounts/{userId}/subscription")
        {
            Content = JsonContent.Create(new { subscriptionStartUtc = start, subscriptionEndUtc = end })
        };
        request.Headers.TryAddWithoutValidation("If-Match", "null");
        return client.SendAsync(request);
    }

    private static async Task<Guid> ReadSaleIdAsync(HttpResponseMessage response)
    {
        using var document = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return document.RootElement.GetProperty("data").GetProperty("id").GetGuid();
    }

    private async Task<T> ReadDb<T>(Func<AppDbContext, Task<T>> query)
    {
        await using var scope = _fixture.Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        return await query(db);
    }
}
