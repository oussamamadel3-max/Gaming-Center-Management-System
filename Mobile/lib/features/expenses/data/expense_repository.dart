import '../../../core/errors/result/result.dart';
import '../../../shared/gaming_formatters.dart';
import 'expense_models.dart';
import 'expense_remote_data_source.dart';

abstract interface class ExpenseRepository {
  Future<Result<List<ExpenseDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    ExpenseCategory? category,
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
  Future<Result<List<ExpenseDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    ExpenseCategory? category,
  }) => _remote.list(fromUtc: fromUtc, toUtc: toUtc, category: category);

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
