import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../application/dashboard_providers.dart';

class DashboardUiState {
  const DashboardUiState({
    this.isLoading = true,
    this.isRefreshing = false,
    this.period = DashboardPeriod.today,
    this.customFrom,
    this.customTo,
    this.data,
    this.errorMessage,
  });

  final bool isLoading;
  final bool isRefreshing;
  final DashboardPeriod period;
  final DateTime? customFrom;
  final DateTime? customTo;
  final DashboardDto? data;
  final String? errorMessage;

  DashboardUiState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    DashboardPeriod? period,
    DateTime? customFrom,
    bool clearCustomFrom = false,
    DateTime? customTo,
    bool clearCustomTo = false,
    DashboardDto? data,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardUiState(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      period: period ?? this.period,
      customFrom: clearCustomFrom ? null : (customFrom ?? this.customFrom),
      customTo: clearCustomTo ? null : (customTo ?? this.customTo),
      data: data ?? this.data,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DashboardController extends Notifier<DashboardUiState> {
  @override
  DashboardUiState build() {
    Future.microtask(load);
    return const DashboardUiState();
  }

  DashboardQuery get _query {
    switch (state.period) {
      case DashboardPeriod.today:
      case DashboardPeriod.week:
      case DashboardPeriod.month:
        return DashboardQuery.forPeriod(state.period);
      case DashboardPeriod.custom:
        if (state.customFrom != null && state.customTo != null) {
          return DashboardQuery(
            fromUtc: state.customFrom!.toUtc(),
            toUtc: state.customTo!.toUtc(),
          );
        }
        return const DashboardQuery();
    }
  }

  Future<void> load({bool refresh = false}) async {
    state = state.copyWith(
      isLoading: !refresh && state.data == null,
      isRefreshing: refresh,
      clearError: true,
    );

    final result = await ref.read(dashboardUseCasesProvider).load(_query);
    switch (result) {
      case Success(:final data):
        state = state.copyWith(
          isLoading: false,
          isRefreshing: false,
          data: data,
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

  void setPeriod(DashboardPeriod period) {
    state = state.copyWith(period: period);
    load(refresh: true);
  }

  Future<void> setCustomRange(DateTime from, DateTime to) async {
    state = state.copyWith(
      period: DashboardPeriod.custom,
      customFrom: from.toUtc(),
      customTo: to.toUtc(),
    );
    await load(refresh: true);
  }
}

final dashboardControllerProvider =
    NotifierProvider<DashboardController, DashboardUiState>(
      DashboardController.new,
    );
