using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Infrastructure.Persistence;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace API.IntegrationTests;

/// <summary>
/// List pages are cut in PostgreSQL: the first page stays within pageSize and totalCount is the full set.
/// </summary>
[Collection("Api")]
public class ListPagingTests
{
    private readonly ApiTestFixture _fixture;

    public ListPagingTests(ApiTestFixture fixture)
    {
        _fixture = fixture;
    }

    private HttpClient CreateClient() => _fixture.CreateClient(new WebApplicationFactoryClientOptions { HandleCookies = false });

    [Fact]
    public async Task SalesPage_DoesNotExceedPageSize_AndTotalCountIsTheRowCount()
    {
        using var client = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(client);
        var customer = await TestApiHelpers.CreateCustomerAsync(client, providerToken);
        client.UseBearer(customer.AccessToken);

        for (var i = 0; i < 3; i++)
        {
            var created = await PostSaleAsync(client, Guid.NewGuid().ToString("N"), SaleBody($"item-{i}"));
            Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        }

        var response = await client.GetAsync("/api/Sales?page=1&pageSize=2");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var document = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        var data = document.RootElement.GetProperty("data");
        Assert.Equal(2, data.GetProperty("items").GetArrayLength());
        Assert.Equal(1, data.GetProperty("page").GetInt32());
        Assert.Equal(2, data.GetProperty("pageSize").GetInt32());
        Assert.True(data.GetProperty("hasNextPage").GetBoolean());

        var stored = await ReadDb(db => db.Sales.CountAsync(s => s.CenterId == customer.CenterId));
        Assert.Equal(stored, data.GetProperty("totalCount").GetInt32());
        Assert.Equal(3, stored);
    }

    [Fact]
    public async Task SalesPage_RejectsPageSizeAboveTheCap()
    {
        using var client = CreateClient();
        var providerToken = await TestApiHelpers.LoginAsServiceProviderAsync(client);
        var customer = await TestApiHelpers.CreateCustomerAsync(client, providerToken);
        client.UseBearer(customer.AccessToken);

        var response = await client.GetAsync("/api/Sales?pageSize=101");
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    private static object SaleBody(string itemName) => new
    {
        items = new[]
        {
            new { itemName, category = 1, quantity = 1, unitPrice = 1.00m }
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

    private async Task<T> ReadDb<T>(Func<AppDbContext, Task<T>> query)
    {
        await using var scope = _fixture.Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        return await query(db);
    }
}
