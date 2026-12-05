using Application.Common.Paging;
using Application.Dtos.Sessions;

namespace Application.Interfaces.Services;

public interface IGamingSessionService
{
    Task<StartSessionResponse> StartAsync(Guid deviceId, CancellationToken cancellationToken = default);
    Task<GamingSessionDto> EndAsync(Guid sessionId, EndSessionRequest request, CancellationToken cancellationToken = default);
    Task<GamingSessionDto> GetByIdAsync(Guid sessionId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<ActiveSessionDto>> GetActiveSessionsAsync(CancellationToken cancellationToken = default);

    /// <summary>
    /// One page of gaming sessions for the current center matching optional filter criteria.
    /// </summary>
    Task<PagedResult<GamingSessionDto>> ListAsync(SessionFilter? filter, PageRequest page, CancellationToken cancellationToken = default);
}
