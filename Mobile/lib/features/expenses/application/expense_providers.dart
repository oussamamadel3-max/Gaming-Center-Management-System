import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged_list.dart';
import '../../../shared/gaming_formatters.dart';
import '../data/expense_models.dart';
import '../data/expense_remote_data_source.dart';
import '../data/expense_repository.dart';

export '../data/expense_models.dart';

final expenseRemoteDataSourceProvider = Provider(
  (ref) => ExpenseRemoteDataSource(ref.watch(dioProvider)),
);

final expenseRepositoryProvider = Provider(
  (ref) =>
      ExpenseRepositoryImpl(remote: ref.watch(expenseRemoteDataSourceProvider)),
);

class ExpenseUseCases {
  ExpenseUseCases(this._ref);
  final Ref _ref;
  ExpenseRepository get _repo => _ref.read(expenseRepositoryProvider);

  Future<Result<PagedList<ExpenseDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    ExpenseCategory? category,
    int page = 1,
    int pageSize = 20,
  }) => _repo.list(
    fromUtc: fromUtc,
    toUtc: toUtc,
    category: category,
    page: page,
    pageSize: pageSize,
  );

  Future<Result<ExpenseDto>> create({
    required ExpenseCategory category,
    required double amount,
    String? description,
  }) => _repo.create(
    category: category,
    amount: amount,
    description: description,
  );
}

final expenseUseCasesProvider = Provider((ref) => ExpenseUseCases(ref));
