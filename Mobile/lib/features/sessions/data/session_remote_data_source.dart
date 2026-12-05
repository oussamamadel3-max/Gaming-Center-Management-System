import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paged_list.dart';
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

  /// Walks sales pages for one session window. The repository still returns the combined list.
  Future<Result<List<SaleDto>>> listSales({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) async {
    final sales = <SaleDto>[];
    var page = 1;
    while (page <= 20) {
      final result = await get<PagedList<SaleDto>>(
        GamingCenterEndpoints.sales,
        queryParameters: {
          'fromUtc': fromUtc.toUtc().toIso8601String(),
          'toUtc': toUtc.toUtc().toIso8601String(),
          'page': page,
          'pageSize': 100,
        },
        parser: (json) => PagedList.parse(json, SaleDto.fromJson),
      );
      switch (result) {
        case Failure_(:final failure):
          return Failure_(failure);
        case Success(:final data):
          sales.addAll(data.items);
          if (!data.hasNextPage) return Success(sales);
          page++;
      }
    }
    return Success(sales);
  }
}