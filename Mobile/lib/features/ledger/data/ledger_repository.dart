import '../../../core/errors/result/result.dart';
import 'ledger_models.dart';
import 'ledger_remote_data_source.dart';

abstract interface class LedgerRepository {
  Future<Result<LedgerDto>> getLedger({
    required DateTime fromUtc,
    required DateTime toUtc,
    LedgerTransactionType? type,
  });
}

class LedgerRepositoryImpl implements LedgerRepository {
  LedgerRepositoryImpl({required LedgerRemoteDataSource remote})
    : _remote = remote;
  final LedgerRemoteDataSource _remote;

  @override
  Future<Result<LedgerDto>> getLedger({
    required DateTime fromUtc,
    required DateTime toUtc,
    LedgerTransactionType? type,
  }) => _remote.getLedger(fromUtc: fromUtc, toUtc: toUtc, type: type);
}
