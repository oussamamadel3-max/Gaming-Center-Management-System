import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import 'session_models.dart';

/// Remote data source for `/api/Sessions*` and sales list for session detail.
class SessionRemoteDataSource extends ApiClient {
  SessionRemoteDataSource(super.dio);

  Future<Result<StartSessionResponse>> start(String deviceId) {
    return post<StartSessionResponse>(
      GamingCenterEndpoints.sessionStart(deviceId),
      parser: (json) => StartSessionResponse.fromJson(
        (json as Map).cast<String, dynamic>(),
      ),
    );
  }

  Future<Result<GamingSessionDto>> end(
    String sessionId,
    EndSessionRequest request,
  ) {
    return post<GamingSessionDto>(
      GamingCenterEndpoints.sessionEnd(sessionId),
      data: request.toJson(),
      parser: (json) =>
          GamingSessionDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<List<ActiveSessionDto>>> listActive() {
    return get<List<ActiveSessionDto>>(
      GamingCenterEndpoints.sessionsActive,
      parser: (json) {
        final list = json is List ? json : const [];
        return list
            .whereType<Map>()
            .map((e) => ActiveSessionDto.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }

  Future<Result<GamingSessionDto>> getById(String sessionId) {
    return get<GamingSessionDto>(
      GamingCenterEndpoints.session(sessionId),
      parser: (json) =>
          GamingSessionDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<List<SaleDto>>> listSales({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) {
    return get<List<SaleDto>>(
      GamingCenterEndpoints.sales,
      queryParameters: {
        'fromUtc': fromUtc.toUtc().toIso8601String(),
        'toUtc': toUtc.toUtc().toIso8601String(),
      },
      parser: (json) {
        final list = json is List ? json : const [];
        return list
            .whereType<Map>()
            .map((e) => SaleDto.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }
}