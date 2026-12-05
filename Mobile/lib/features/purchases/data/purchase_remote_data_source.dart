import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paged_list.dart';
import '../../../core/network/idempotency_key.dart';
import '../../../shared/gaming_formatters.dart';
import 'purchase_models.dart';

class PurchaseRemoteDataSource extends ApiClient {
  PurchaseRemoteDataSource(super.dio);

  Future<Result<PagedList<PurchaseDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    int page = 1,
    int pageSize = 20,
  }) {
    final q = <String, dynamic>{'page': page, 'pageSize': pageSize};
    if (fromUtc != null) q['fromUtc'] = fromUtc.toUtc().toIso8601String();
    if (toUtc != null) q['toUtc'] = toUtc.toUtc().toIso8601String();
    return get<PagedList<PurchaseDto>>(
      GamingCenterEndpoints.purchases,
      queryParameters: q,
      parser: (json) => PagedList.parse(json, PurchaseDto.fromJson),
    );
  }

  Future<Result<PurchaseDto>> create({
    required String itemName,
    required SaleItemCategory category,
    required double totalPaidAmount,
    String? description,
  }) {
    return post<PurchaseDto>(
      GamingCenterEndpoints.purchases,
      headers: idempotencyHeaders(),
      data: {
        'itemName': itemName,
        'category': category.apiValue,
        'totalPaidAmount': totalPaidAmount,
        'description': description,
      },
      parser: (json) => PurchaseDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }
}
