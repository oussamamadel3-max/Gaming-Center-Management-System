using Application.Dtos.Sessions;

namespace Application.Interfaces.Services;

public interface IGamingSessionService
{
    Task<StartSessionResponse> StartAsync(Guid deviceId, CancellationToken cancellationToken = default);
    Task<GamingSessionDto> EndAsync(Guid sessionId, EndSessionRequest request, CancellationToken cancellationToken = default);
    Task<GamingSessionDto> GetByIdAsync(Guid sessionId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<ActiveSessionDto>> GetActiveSessionsAsync(CancellationToken cancellationToken = default);
}
