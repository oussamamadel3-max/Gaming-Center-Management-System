using System.Globalization;
using Application.Common.Security;
using Application.Exceptions;
using Application.Interfaces.Services;

namespace API.Live;

/// <summary>Reads idempotency and concurrency headers and publishes a center refresh after a successful mutation.</summary>
public class LiveRequestContext
{
    public const string IdempotencyHeader = "Idempotency-Key";

    private readonly IHttpContextAccessor _http;
    private readonly ICurrentUser _currentUser;
    private readonly ILiveEventPublisher _live;

    public LiveRequestContext(IHttpContextAccessor http, ICurrentUser currentUser, ILiveEventPublisher live)
    {
        _http = http;
        _currentUser = currentUser;
        _live = live;
    }

    /// <summary>The raw <c>Idempotency-Key</c> header, or null when it is absent.</summary>
    public string? IdempotencyKey
        => _http.HttpContext?.Request.Headers[IdempotencyHeader].ToString();

    /// <summary>
    /// The <c>If-Match</c> value as the <c>UpdatedAt</c> the client last read.
    /// The literal <c>null</c> means the center has never been updated.
    /// </summary>
    public DateTimeOffset? ReadIfMatch()
    {
        var raw = _http.HttpContext?.Request.Headers.IfMatch.ToString();
        if (string.IsNullOrWhiteSpace(raw))
            throw new BadRequestException("ترويسة If-Match مطلوبة.");

        raw = raw.Trim().Trim('"');
        if (string.Equals(raw, "null", StringComparison.OrdinalIgnoreCase))
            return null;

        if (!DateTimeOffset.TryParse(raw, CultureInfo.InvariantCulture, DateTimeStyles.RoundtripKind, out var parsed))
            throw new BadRequestException("قيمة If-Match غير صالحة.");

        return parsed;
    }

    /// <summary>Notifies the caller's center that <paramref name="area"/> changed. No amounts are sent.</summary>
    public Task PublishStoreAsync(string area, CancellationToken cancellationToken = default)
    {
        if (_currentUser.CenterId is not Guid centerId)
            return Task.CompletedTask;

        return _live.PublishStoreDataUpdatedAsync(centerId, area, cancellationToken);
    }
}
