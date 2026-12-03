import '../../../core/errors/result/result.dart';
import '../../../shared/gaming_formatters.dart';
import 'purchase_models.dart';
import 'purchase_remote_data_source.dart';

abstract interface class PurchaseRepository {
  Future<Result<List<PurchaseDto>>> list({DateTime? fromUtc, DateTime? toUtc});
  Future<Result<PurchaseDto>> create({
    required String itemName,
    required SaleItemCategory category,
    required double totalPaidAmount,
    String? description,
  });
}

class PurchaseRepositoryImpl implements PurchaseRepository {
  PurchaseRepositoryImpl({required PurchaseRemoteDataSource remote}) : _remote = remote;
  final PurchaseRemoteDataSource _remote;
  @override
  Future<Result<List<PurchaseDto>>> list({DateTime? fromUtc, DateTime? toUtc}) =>
      _remote.list(fromUtc: fromUtc, toUtc: toUtc);
  @override
  Future<Result<PurchaseDto>> create({
    required String itemName,
    required SaleItemCategory category,
    required double totalPaidAmount,
    String? description,
  }) => _remote.create(
    itemName: itemName,
    category: category,
    totalPaidAmount: totalPaidAmount,
    description: description,
  );
}
