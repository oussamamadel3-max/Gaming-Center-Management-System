import '../../../core/errors/result/result.dart';
import '../../../core/network/paged_list.dart';
import 'sale_models.dart';
import 'sale_remote_data_source.dart';

abstract interface class SaleRepository {
  Future<Result<PagedList<SaleDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    int page = 1,
    int pageSize = 20,
  });
  Future<Result<SaleDto>> getById(String id);
  Future<Result<SaleDto>> create(CreateSaleRequest request);
  Future<Result<List<ItemSuggestionDto>>> suggest(String prefix);
  Future<Result<List<ActiveSessionOption>>> listActiveSessions();
}

class SaleRepositoryImpl implements SaleRepository {
  SaleRepositoryImpl({required SaleRemoteDataSource remote}) : _remote = remote;
  final SaleRemoteDataSource _remote;

  @override
  Future<Result<PagedList<SaleDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    int page = 1,
    int pageSize = 20,
  }) =>
      _remote.list(fromUtc: fromUtc, toUtc: toUtc, page: page, pageSize: pageSize);

  @override
  Future<Result<SaleDto>> getById(String id) => _remote.getById(id);

  @override
  Future<Result<SaleDto>> create(CreateSaleRequest request) =>
      _remote.create(request);

  @override
  Future<Result<List<ItemSuggestionDto>>> suggest(String prefix) =>
      _remote.suggest(prefix);

  @override
  Future<Result<List<ActiveSessionOption>>> listActiveSessions() =>
      _remote.listActiveSessions();
}
