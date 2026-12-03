import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../application/session_providers.dart';

class SessionDetailUiState {
  const SessionDetailUiState({
    this.isLoading = true,
    this.session,
    this.linkedSales = const [],
    this.errorMessage,
  });

  final bool isLoading;
  final GamingSessionDto? session;
  final List<SaleDto> linkedSales;
  final String? errorMessage;

  double get linkedSalesTotal =>
      linkedSales.fold<double>(0, (sum, s) => sum + s.totalAmount);

  double get grandTotal =>
      (session?.manualPlayCost ?? 0) + linkedSalesTotal;

  SessionDetailUiState copyWith({
    bool? isLoading,
    GamingSessionDto? session,
    List<SaleDto>? linkedSales,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SessionDetailUiState(
      isLoading: isLoading ?? this.isLoading,
      session: session ?? this.session,
      linkedSales: linkedSales ?? this.linkedSales,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SessionDetailController extends FamilyNotifier<SessionDetailUiState, String> {
  @override
  SessionDetailUiState build(String arg) {
    Future.microtask(load);
    return const SessionDetailUiState();
  }

  String get sessionId => arg;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final useCases = ref.read(sessionUseCasesProvider);

    final sessionResult = await useCases.getById(sessionId);
    if (sessionResult is Failure_<GamingSessionDto>) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: sessionResult.failure.message,
      );
      return;
    }

    final session = (sessionResult as Success<GamingSessionDto>).data;
    final toUtc = session.endTimeUtc ?? DateTime.now().toUtc();
    final salesResult = await useCases.listSales(
      fromUtc: session.startTimeUtc,
      toUtc: toUtc,
    );

    var linked = const <SaleDto>[];
    if (salesResult is Success<List<SaleDto>>) {
      linked = salesResult.data
          .where((s) => s.gamingSessionId == sessionId)
          .toList();
    }

    state = state.copyWith(
      isLoading: false,
      session: session,
      linkedSales: linked,
      clearError: true,
    );
  }
}

final sessionDetailControllerProvider = NotifierProvider.family<
  SessionDetailController,
  SessionDetailUiState,
  String
>(SessionDetailController.new);