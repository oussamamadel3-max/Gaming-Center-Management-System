using System.Text.Json;
using Application.Dtos.Sessions;

namespace Application.Tests.Nfr;

/// <summary>
/// `TASK-014` — automated, backend-side verification of `NFR-012`'s invariant: session duration
/// and all monetary (`USD`) values must stay correct regardless of the device's local timezone.
/// The SRS's own verification note (§11, `NFR-012`) describes a manual pass with a physical
/// Flutter device whose timezone is changed; that device-level pass cannot run here because the
/// Flutter screens that would exercise it (`TASK-019`/`TASK-021`, Group 7) are not built yet.
/// What *is* verifiable from this repository is the server-side half of the contract the mobile
/// client will rely on: every timestamp is an absolute UTC instant (`DateTimeOffset`), duration
/// is computed purely from two such instants (so it cannot depend on either side's local
/// timezone), and the JSON wire format round-trips any client-supplied UTC offset without drift.
/// </summary>
public class Nfr012TimezoneAndCurrencyTests
{
    [Theory]
    [InlineData(0)]
    [InlineData(-5)]
    [InlineData(3)]
    [InlineData(9)]
    public void Elapsed_ComputedFromUtcInstants_IsIdenticalRegardlessOfOffsetUsedToRepresentNow(int offsetHours)
    {
        var startUtc = new DateTimeOffset(2026, 12, 3, 8, 0, 0, TimeSpan.Zero);
        var nowUtc = new DateTimeOffset(2026, 12, 3, 9, 30, 0, TimeSpan.Zero);

        // The same absolute instant as `nowUtc`, merely re-expressed under a different UTC
        // offset — exactly what a device set to a non-UTC timezone would produce.
        var nowAtOtherOffset = nowUtc.ToOffset(TimeSpan.FromHours(offsetHours));

        var dtoUtc = new ActiveSessionDto { StartTimeUtc = startUtc, ServerUtcNow = nowUtc };
        var dtoOtherOffset = new ActiveSessionDto { StartTimeUtc = startUtc, ServerUtcNow = nowAtOtherOffset };

        Assert.Equal(TimeSpan.FromMinutes(90), dtoUtc.Elapsed);
        Assert.Equal(dtoUtc.Elapsed, dtoOtherOffset.Elapsed);
    }

    [Theory]
    [InlineData("+00:00")]
    [InlineData("-08:00")]
    [InlineData("+05:30")]
    [InlineData("+14:00")]
    public void DateTimeOffset_JsonRoundTrip_PreservesAbsoluteInstant_AcrossAnyClientOffset(string offset)
    {
        // Same wall-clock reading, but as a device in a different timezone would report it —
        // i.e. the same local "2026-12-03T20:15:00" tagged with its own UTC offset.
        var instant = DateTimeOffset.Parse($"2026-12-03T20:15:00{offset}");

        var json = JsonSerializer.Serialize(instant);
        var roundTripped = JsonSerializer.Deserialize<DateTimeOffset>(json);

        Assert.Equal(instant.UtcDateTime, roundTripped.UtcDateTime);
        Assert.Equal(instant.ToUniversalTime(), roundTripped.ToUniversalTime());
    }

    [Theory]
    [InlineData(5.00)]
    [InlineData(12.50)]
    [InlineData(0.01)]
    [InlineData(1234567.89)]
    public void MonetaryDecimal_JsonRoundTrip_NoRoundingDrift_StaysExactForUsdValues(double rawValue)
    {
        var amount = (decimal)rawValue;

        var json = JsonSerializer.Serialize(amount);
        var roundTripped = JsonSerializer.Deserialize<decimal>(json);

        Assert.Equal(amount, roundTripped);
    }

    [Fact]
    public void ProductionSource_NeverUsesLocalDateTimeNow_OnlyServerAuthoritativeUtc()
    {
        var solutionRoot = FindSolutionRoot();
        var violations = new List<string>();

        foreach (var project in new[] { "Domain", "Application" })
        {
            var projectDir = Path.Combine(solutionRoot, project);
            if (!Directory.Exists(projectDir))
                continue;

            foreach (var file in Directory.EnumerateFiles(projectDir, "*.cs", SearchOption.AllDirectories))
            {
                if (file.Contains($"{Path.DirectorySeparatorChar}obj{Path.DirectorySeparatorChar}")
                    || file.Contains($"{Path.DirectorySeparatorChar}bin{Path.DirectorySeparatorChar}"))
                    continue;

                var text = File.ReadAllText(file);
                if (text.Contains("DateTime.Now", StringComparison.Ordinal))
                    violations.Add(file);
            }
        }

        Assert.True(violations.Count == 0,
            $"Found local-time `DateTime.Now` usage (violates BR-005/NFR-012 server-authoritative UTC timing) in: {string.Join(", ", violations)}");
    }

    private static string FindSolutionRoot()
    {
        var dir = AppContext.BaseDirectory;
        var current = new DirectoryInfo(dir);
        while (current is not null && !File.Exists(Path.Combine(current.FullName, "Backend.sln")))
            current = current.Parent;

        return current?.FullName ?? throw new InvalidOperationException("Could not locate Backend.sln from the test output directory.");
    }
}
