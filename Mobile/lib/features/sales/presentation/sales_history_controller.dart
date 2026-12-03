import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../application/sale_providers.dart';

class SalesHistoryUiState {
  SalesHistoryUiState({
    this.isLoading = true,
    this.isRefreshing = false,
    this.sales = const [],
    this.search = '',
    DateTime? fromUtc,
    DateTime? toUtc,
    this.errorMessage,
  })  : fromUtc = fromUtc ?? DateTime.now().toUtc().subtract(const Duration(days: 30)),
        toUtc = toUtc ?? DateTime.now().toUtc();

  final bool isLoading;
  final bool isRefreshing;
  final List<SaleDto> sales;
  final String search;
  final DateTime fromUtc;
  final DateTime toUtc;
  final String? errorMessage;

  List<SaleDto> get filtered {
    final q = search.trim().toLowerCase();
    if (q.isEmpty) return sales;
    return sales
        .where(
          (s) =>
              '#${s.saleNumber}'.contains(q) ||
              s.items.any((i) => i.itemName.toLowerCase().contains(q)),
        )
        .toList();
  }

  SalesHistoryUiState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    List<SaleDto>? sales,
    String? search,
    DateTime? fromUtc,
    DateTime? toUtc,
    String? errorMessage,
    bool clearError = false,
  }) =>
      SalesHistoryUiState(
        isLoading: isLoading ?? this.isLoading,
        isRefreshing: isRefreshing ?? this.isRefreshing,
        sales: sales ?? this.sales,
        search: search ?? this.search,
        fromUtc: fromUtc ?? this.fromUtc,
        toUtc: toUtc ?? this.toUtc,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

class SalesHistoryController extends Notifier<SalesHistoryUiState> {
  @override
  SalesHistoryUiState build() {
    Future.microtask(() => load());
    return SalesHistoryUiState();
  }

  Future<void> load({bool refresh = false}) async {
    state = state.copyWith(
      isLoading: !refresh && state.sales.isEmpty,
      isRefreshing: refresh,
      clearError: true,
    );

    final result = await ref.read(saleUseCasesProvider).list(
          fromUtc: state.fromUtc,
          toUtc: state.toUtc,
        );

    switch (result) {
      case Success(:final data):
        state = state.copyWith(
          isLoading: false,
          isRefreshing: false,
          sales: data,
          clearError: true,
        );
      case Failure_(:final failure):
        state = state.copyWith(
          isLoading: false,
          isRefreshing: false,
          errorMessage: failure.message,
        );
    }
  }

  void setSearch(String v) => state = state.copyWith(search: v);

  Future<void> setLast30Days() async {
    final to = DateTime.now().toUtc();
    state = state.copyWith(
      fromUtc: to.subtract(const Duration(days: 30)),
      toUtc: to,
    );
    await load(refresh: true);
  }

  Future<void> setCustomRange(DateTime fromLocal, DateTime toLocal) async {
    final from = DateTime.utc(
      fromLocal.year,
      fromLocal.month,
      fromLocal.day,
    );
    final to = DateTime.utc(
      toLocal.year,
      toLocal.month,
      toLocal.day,
      23,
      59,
      59,
    );
    state = state.copyWith(fromUtc: from, toUtc: to);
    await load(refresh: true);
  }
}

final salesHistoryControllerProvider =
    NotifierProvider<SalesHistoryController, SalesHistoryUiState>(
      SalesHistoryController.new,
    );