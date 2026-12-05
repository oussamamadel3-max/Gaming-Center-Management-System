import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../application/sale_providers.dart';

/// Presentation-only display filter for the sales history list (matches
/// the HTML reference's "الكل / مرتبطة بجلسة / مستقلة" chips); it filters
/// the already-fetched [SalesHistoryUiState.sales] list and does not affect
/// the date-range fetch.
enum SalesLinkFilter { all, linked, independent }

class SalesHistoryUiState {
  SalesHistoryUiState({
    this.isLoading = true,
    this.isRefreshing = false,
    this.sales = const [],
    this.search = '',
    DateTime? fromUtc,
    DateTime? toUtc,
    this.errorMessage,
    this.isCustomRange = false,
    this.linkFilter = SalesLinkFilter.all,
    this.page = 1,
    this.hasNextPage = false,
    this.isLoadingMore = false,
  })  : fromUtc = fromUtc ?? DateTime.now().toUtc().subtract(const Duration(days: 30)),
        toUtc = toUtc ?? DateTime.now().toUtc();

  final bool isLoading;
  final bool isRefreshing;
  final List<SaleDto> sales;
  final String search;
  final DateTime fromUtc;
  final DateTime toUtc;
  final String? errorMessage;
  final SalesLinkFilter linkFilter;

  /// Whether the user picked an explicit period via [_pickRange]/
  /// `setCustomRange`. While `false`, [SalesHistoryController.load] keeps
  /// the window anchored to "now" on every refresh instead of reusing the
  /// window captured the first time the screen opened (`DEF-13`).
  final bool isCustomRange;
  final int page;
  final bool hasNextPage;
  final bool isLoadingMore;

  List<SaleDto> get filtered {
    final q = search.trim().toLowerCase();
    return sales.where((s) {
      final matchesSearch = q.isEmpty ||
          '#${s.saleNumber}'.contains(q) ||
          s.items.any((i) => i.itemName.toLowerCase().contains(q));
      final matchesLink = switch (linkFilter) {
        SalesLinkFilter.all => true,
        SalesLinkFilter.linked => s.gamingSessionId != null,
        SalesLinkFilter.independent => s.gamingSessionId == null,
      };
      return matchesSearch && matchesLink;
    }).toList();
  }

  /// Sum of today's sales (local calendar day), for the header metric.
  double get todayTotal {
    final now = DateTime.now();
    return sales
        .where((s) {
          final local = s.saleDateTimeUtc.toLocal();
          return local.year == now.year &&
              local.month == now.month &&
              local.day == now.day;
        })
        .fold(0.0, (sum, s) => sum + s.totalAmount);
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
    bool? isCustomRange,
    SalesLinkFilter? linkFilter,
    int? page,
    bool? hasNextPage,
    bool? isLoadingMore,
  }) =>
      SalesHistoryUiState(
        isLoading: isLoading ?? this.isLoading,
        isRefreshing: isRefreshing ?? this.isRefreshing,
        sales: sales ?? this.sales,
        search: search ?? this.search,
        fromUtc: fromUtc ?? this.fromUtc,
        toUtc: toUtc ?? this.toUtc,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        isCustomRange: isCustomRange ?? this.isCustomRange,
        linkFilter: linkFilter ?? this.linkFilter,
        page: page ?? this.page,
        hasNextPage: hasNextPage ?? this.hasNextPage,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      );
}

class SalesHistoryController extends Notifier<SalesHistoryUiState> {
  @override
  SalesHistoryUiState build() {
    Future.microtask(() => load());
    return SalesHistoryUiState();
  }

  Future<void> load({bool refresh = false}) async {
    // While the user has not picked an explicit period, keep the window
    // anchored to "now" on every load/refresh so a record created after the
    // screen was first opened is not silently excluded forever (`DEF-13`).
    final to = state.isCustomRange ? state.toUtc : DateTime.now().toUtc();
    final from = state.isCustomRange
        ? state.fromUtc
        : to.subtract(const Duration(days: 30));

    state = state.copyWith(
      isLoading: !refresh && state.sales.isEmpty,
      isRefreshing: refresh,
      clearError: true,
      fromUtc: from,
      toUtc: to,
    );

    final result = await ref.read(saleUseCasesProvider).list(
          fromUtc: state.fromUtc,
          toUtc: state.toUtc,
          page: 1,
        );

    switch (result) {
      case Success(:final data):
        state = state.copyWith(
          isLoading: false,
          isRefreshing: false,
          sales: data.items,
          page: data.page,
          hasNextPage: data.hasNextPage,
          isLoadingMore: false,
          clearError: true,
        );
      case Failure_(:final failure):
        state = state.copyWith(
          isLoading: false,
          isRefreshing: false,
          isLoadingMore: false,
          errorMessage: failure.message,
        );
    }
  }

  /// Appends the next page. A revision reload calls [load], which replaces page 1.
  Future<void> loadMore() async {
    if (!state.hasNextPage || state.isLoadingMore || state.isLoading) return;
    final from = state.fromUtc;
    final to = state.toUtc;
    final next = state.page + 1;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    final result = await ref.read(saleUseCasesProvider).list(
          fromUtc: from,
          toUtc: to,
          page: next,
        );
    if (state.fromUtc != from || state.toUtc != to) return;
    switch (result) {
      case Success(:final data):
        state = state.copyWith(
          isLoadingMore: false,
          sales: [...state.sales, ...data.items],
          page: data.page,
          hasNextPage: data.hasNextPage,
        );
      case Failure_(:final failure):
        state = state.copyWith(isLoadingMore: false, errorMessage: failure.message);
    }
  }

  void setSearch(String v) => state = state.copyWith(search: v);

  void setLinkFilter(SalesLinkFilter v) => state = state.copyWith(linkFilter: v);

  Future<void> setLast30Days() async {
    final to = DateTime.now().toUtc();
    state = state.copyWith(
      fromUtc: to.subtract(const Duration(days: 30)),
      toUtc: to,
      isCustomRange: false,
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
    state = state.copyWith(fromUtc: from, toUtc: to, isCustomRange: true);
    await load(refresh: true);
  }
}

final salesHistoryControllerProvider =
    NotifierProvider<SalesHistoryController, SalesHistoryUiState>(
      SalesHistoryController.new,
    );