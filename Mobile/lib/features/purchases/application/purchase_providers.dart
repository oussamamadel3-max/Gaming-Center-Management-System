import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged_list.dart';
import '../../../shared/gaming_formatters.dart';
import '../data/purchase_models.dart';
import '../data/purchase_remote_data_source.dart';
import '../data/purchase_repository.dart';

export '../data/purchase_models.dart';

final purchaseRemoteDataSourceProvider = Provider((ref) => PurchaseRemoteDataSource(ref.watch(dioProvider)));
final purchaseRepositoryProvider = Provider((ref) => PurchaseRepositoryImpl(remote: ref.watch(purchaseRemoteDataSourceProvider)));

class PurchaseUseCases {
  PurchaseUseCases(this._ref);
  final Ref _ref;
  PurchaseRepository get _repo => _ref.read(purchaseRepositoryProvider);
  Future<Result<PagedList<PurchaseDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    int page = 1,
    int pageSize = 20,
  }) =>
      _repo.list(fromUtc: fromUtc, toUtc: toUtc, page: page, pageSize: pageSize);
  Future<Result<PurchaseDto>> create({
    required String itemName,
    required SaleItemCategory category,
    required double totalPaidAmount,
    String? description,
  }) => _repo.create(itemName: itemName, category: category, totalPaidAmount: totalPaidAmount, description: description);
}

final purchaseUseCasesProvider = Provider((ref) => PurchaseUseCases(ref));
