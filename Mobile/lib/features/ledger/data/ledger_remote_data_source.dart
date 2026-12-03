import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import 'ledger_models.dart';

class LedgerRemoteDataSource extends ApiClient {
  LedgerRemoteDataSource(super.dio);

  Future<Result<LedgerDto>> getLedger({
    required DateTime fromUtc,
    required DateTime toUtc,
    LedgerTransactionType? type,
  }) {
    final q = <String, dynamic>{
      'fromUtc': fromUtc.toUtc().toIso8601String(),
      'toUtc': toUtc.toUtc().toIso8601String(),
    };
    if (type != null) q['type'] = type.apiValue;
    return get<LedgerDto>(
      GamingCenterEndpoints.reportsLedger,
      queryParameters: q,
      parser: (json) =>
          LedgerDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }
}
