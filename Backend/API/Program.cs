using System.Threading.RateLimiting;
using API.Extensions;
using API.Live;
using API.Middleware;
using Application.Common.Security;
using Application.DependencyInjection;
using Application.Interfaces.Services;
using FluentValidation.AspNetCore;
using Infrastructure;
using Infrastructure.Persistence;

var builder = WebApplication.CreateBuilder(args);

EnvironmentBoundary.EnsureRemoteEnvironmentIsolated(
    builder.Environment.EnvironmentName,
    builder.Configuration.GetConnectionString("DefaultConnection"),
    builder.Configuration["Jwt:SigningKey"]);

builder.WebHost.ConfigureKestrel(options => options.AddServerHeader = false);

builder.Services.AddControllers()
    .AddJsonOptions(options =>
    {
        options.JsonSerializerOptions.PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.CamelCase;
    });

builder.Services.AddHttpContextAccessor();

builder.Services
    .AddApplicationServices()
    .AddInfrastructureServices(builder.Configuration)
    .AddJwtAuthentication(builder.Configuration)
    .AddSwaggerDocumentation(builder.Environment)
    .AddFrontendCors(builder.Configuration)
    .AddCookieSecurity(builder.Environment)
    .AddApiValidationBehavior();

builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.OnRejected = async (context, cancellationToken) =>
    {
        if (context.HttpContext.Response.HasStarted)
            return;

        context.HttpContext.Response.StatusCode = StatusCodes.Status429TooManyRequests;
        await context.HttpContext.Response.WriteAsJsonAsync(new
        {
            success = false,
            code = "RATE_LIMITED",
            message = "تجاوزت الحد المسموح. أعد المحاولة بعد قليل.",
            errors = new { }
        }, cancellationToken);
    };
    options.AddPolicy("auth", httpContext =>
    {
        var key = httpContext.Connection.RemoteIpAddress?.ToString() ?? "anon";
        if (builder.Environment.IsEnvironment("Testing"))
        {
            var testIp = httpContext.Request.Headers["X-Test-Ip"].ToString();
            if (!string.IsNullOrWhiteSpace(testIp))
                key = testIp;
        }

        return RateLimitPartition.GetFixedWindowLimiter($"auth:{key}", _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = 10,
            Window = TimeSpan.FromMinutes(1),
            QueueLimit = 0
        });
    });
    options.GlobalLimiter = PartitionedRateLimiter.Create<HttpContext, string>(context =>
    {
        var key = context.User.Identity?.IsAuthenticated == true
            ? context.User.Identity!.Name ?? context.Connection.RemoteIpAddress?.ToString() ?? "anon"
            : context.Connection.RemoteIpAddress?.ToString() ?? "anon";

        return RateLimitPartition.GetFixedWindowLimiter(key, _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = 200,
            Window = TimeSpan.FromMinutes(1),
            QueueLimit = 0
        });
    });
});

builder.Services.AddFluentValidationAutoValidation();
builder.Services.AddHealthChecks();
builder.Services.AddSignalR();
builder.Services.AddSingleton<ILiveEventPublisher, SignalRLiveEventPublisher>();
builder.Services.AddScoped<LiveRequestContext>();

var app = builder.Build();

app.UseErrorHandling();
app.UseRouting();
app.UseSwaggerDocumentation(app.Environment);
app.UseFrontendCors();

if (!app.Environment.IsDevelopment())
    app.UseHttpsRedirection();

app.UseCookieSecurity();
app.UseAuthentication();
app.UseRateLimiter();
app.UseMiddleware<CsrfValidationMiddleware>();
app.UseAuthorization();
app.UseMiddleware<CurrentUserMiddleware>();

app.MapControllers();
app.MapHub<LiveHub>("/hubs/live");
app.MapHealthChecks("/health").DisableRateLimiting();

if (!app.Environment.IsEnvironment("Testing"))
{
    try
    {
        await DbInitializer.SeedAsync(app.Services);
        Console.WriteLine("Database seeding completed.");
    }
    catch (Exception ex)
    {
        Console.WriteLine($"Database seeding failed: {ex.Message}");
        if (ex is InvalidOperationException || !app.Environment.IsDevelopment())
            throw;
    }
}


app.Run();

public partial class Program;
