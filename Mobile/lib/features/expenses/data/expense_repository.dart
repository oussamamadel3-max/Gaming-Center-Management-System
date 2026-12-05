import '../../../core/errors/result/result.dart';
import '../../../core/network/paged_list.dart';
import '../../../shared/gaming_formatters.dart';
import 'expense_models.dart';
import 'expense_remote_data_source.dart';

abstract interface class ExpenseRepository {
  Future<Result<PagedList<ExpenseDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    ExpenseCategory? category,
    int page = 1,
    int pageSize = 20,
  });
  Future<Result<ExpenseDto>> create({
    required ExpenseCategory category,
    required double amount,
    String? description,
  });
}

class ExpenseRepositoryImpl implements ExpenseRepository {
  ExpenseRepositoryImpl({required ExpenseRemoteDataSource remote})
    : _remote = remote;
  final ExpenseRemoteDataSource _remote;

  @override
  Future<Result<PagedList<ExpenseDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    ExpenseCategory? category,
    int page = 1,
    int pageSize = 20,
  }) => _remote.list(
    fromUtc: fromUtc,
    toUtc: toUtc,
    category: category,
    page: page,
    pageSize: pageSize,
  );

  @override
  Future<Result<ExpenseDto>> create({
    required ExpenseCategory category,
    required double amount,
    String? description,
  }) => _remote.create(
    category: category,
    amount: amount,
    description: description,
  );
}
