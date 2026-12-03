import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../data/ledger_models.dart';
import '../data/ledger_remote_data_source.dart';
import '../data/ledger_repository.dart';

export '../data/ledger_models.dart';

final ledgerRemoteDataSourceProvider = Provider(
  (ref) => LedgerRemoteDataSource(ref.watch(dioProvider)),
);

final ledgerRepositoryProvider = Provider(
  (ref) =>
      LedgerRepositoryImpl(remote: ref.watch(ledgerRemoteDataSourceProvider)),
);

class LedgerUseCases {
  LedgerUseCases(this._ref);
  final Ref _ref;

  Future<Result<LedgerDto>> load({
    required DateTime fromUtc,
    required DateTime toUtc,
    LedgerTransactionType? type,
  }) => _ref
      .read(ledgerRepositoryProvider)
      .getLedger(fromUtc: fromUtc, toUtc: toUtc, type: type);
}

final ledgerUseCasesProvider = Provider((ref) => LedgerUseCases(ref));
