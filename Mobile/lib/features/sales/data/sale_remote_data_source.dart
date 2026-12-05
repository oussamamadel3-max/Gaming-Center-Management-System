import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paged_list.dart';
import '../../../core/network/idempotency_key.dart';
import 'sale_models.dart';

class SaleRemoteDataSource extends ApiClient {
  SaleRemoteDataSource(super.dio);

  Future<Result<PagedList<SaleDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    int page = 1,
    int pageSize = 20,
  }) {
    final q = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
    };
    if (fromUtc != null) q['fromUtc'] = fromUtc.toUtc().toIso8601String();
    if (toUtc != null) q['toUtc'] = toUtc.toUtc().toIso8601String();
    return get<PagedList<SaleDto>>(
      GamingCenterEndpoints.sales,
      queryParameters: q,
      parser: (json) => PagedList.parse(json, SaleDto.fromJson),
    );
  }

  Future<Result<SaleDto>> getById(String id) {
    return get<SaleDto>(
      GamingCenterEndpoints.sale(id),
      parser: (json) => SaleDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<SaleDto>> create(CreateSaleRequest request) {
    return post<SaleDto>(
      GamingCenterEndpoints.sales,
      data: request.toJson(),
      headers: idempotencyHeaders(),
      parser: (json) => SaleDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<List<ItemSuggestionDto>>> suggest(String prefix) {
    return get<List<ItemSuggestionDto>>(
      GamingCenterEndpoints.salesSuggest,
      queryParameters: {'prefix': prefix},
      parser: (json) {
        final list = json is List ? json : const [];
        return list
            .whereType<Map>()
            .map((e) => ItemSuggestionDto.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }

  Future<Result<List<ActiveSessionOption>>> listActiveSessions() {
    return get<List<ActiveSessionOption>>(
      GamingCenterEndpoints.sessionsActive,
      parser: (json) {
        final list = json is List ? json : const [];
        return list
            .whereType<Map>()
            .map(
              (e) => ActiveSessionOption.fromJson(e.cast<String, dynamic>()),
            )
            .toList();
      },
    );
  }
}
