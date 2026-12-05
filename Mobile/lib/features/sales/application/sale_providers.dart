import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged_list.dart';
import '../data/sale_models.dart';
import '../data/sale_remote_data_source.dart';
import '../data/sale_repository.dart';

export '../data/sale_models.dart';

final saleRemoteDataSourceProvider = Provider<SaleRemoteDataSource>(
  (ref) => SaleRemoteDataSource(ref.watch(dioProvider)),
);

final saleRepositoryProvider = Provider<SaleRepository>(
  (ref) => SaleRepositoryImpl(remote: ref.watch(saleRemoteDataSourceProvider)),
);

class SaleUseCases {
  SaleUseCases(this._ref);
  final Ref _ref;
  SaleRepository get _repo => _ref.read(saleRepositoryProvider);

  Future<Result<PagedList<SaleDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    int page = 1,
    int pageSize = 20,
  }) =>
      _repo.list(fromUtc: fromUtc, toUtc: toUtc, page: page, pageSize: pageSize);

  Future<Result<SaleDto>> getById(String id) => _repo.getById(id);

  Future<Result<SaleDto>> create(CreateSaleRequest request) =>
      _repo.create(request);

  Future<Result<List<ItemSuggestionDto>>> suggest(String prefix) =>
      _repo.suggest(prefix);

  Future<Result<List<ActiveSessionOption>>> listActiveSessions() =>
      _repo.listActiveSessions();
}

final saleUseCasesProvider = Provider<SaleUseCases>(
  (ref) => SaleUseCases(ref),
);
