import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/idempotency_key.dart';
import '../../../shared/gaming_formatters.dart';
import 'expense_models.dart';

class ExpenseRemoteDataSource extends ApiClient {
  ExpenseRemoteDataSource(super.dio);

  Future<Result<List<ExpenseDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    ExpenseCategory? category,
  }) {
    final q = <String, dynamic>{};
    if (fromUtc != null) q['fromUtc'] = fromUtc.toUtc().toIso8601String();
    if (toUtc != null) q['toUtc'] = toUtc.toUtc().toIso8601String();
    if (category != null) q['category'] = category.apiValue;
    return get<List<ExpenseDto>>(
      GamingCenterEndpoints.expenses,
      queryParameters: q,
      parser: (json) {
        final list = json is List ? json : const [];
        return list
            .whereType<Map>()
            .map((e) => ExpenseDto.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }

  Future<Result<ExpenseDto>> create({
    required ExpenseCategory category,
    required double amount,
    String? description,
  }) {
    return post<ExpenseDto>(
      GamingCenterEndpoints.expenses,
      headers: idempotencyHeaders(),
      data: {
        'category': category.apiValue,
        'amount': amount,
        'description': description,
      },
      parser: (json) =>
          ExpenseDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }
}
