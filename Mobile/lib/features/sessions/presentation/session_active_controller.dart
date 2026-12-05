import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures/failure.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/sync/data_revision.dart';
import '../application/session_providers.dart';

class SessionActiveUiState {
  const SessionActiveUiState({
    this.isLoading = true,
    this.isStarting = false,
    this.isEnding = false,
    this.activeSession,
    this.errorMessage,
    this.actionError,
  });

  final bool isLoading;
  final bool isStarting;
  final bool isEnding;
  final ActiveSessionDto? activeSession;
  final String? errorMessage;
  final String? actionError;

  bool get hasActiveSession => activeSession != null;

  SessionActiveUiState copyWith({
    bool? isLoading,
    bool? isStarting,
    bool? isEnding,
    ActiveSessionDto? activeSession,
    bool clearActiveSession = false,
    String? errorMessage,
    bool clearError = false,
    String? actionError,
    bool clearActionError = false,
  }) {
    return SessionActiveUiState(
      isLoading: isLoading ?? this.isLoading,
      isStarting: isStarting ?? this.isStarting,
      isEnding: isEnding ?? this.isEnding,
      activeSession: clearActiveSession
          ? null
          : (activeSession ?? this.activeSession),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionError: clearActionError
          ? null
          : (actionError ?? this.actionError),
    );
  }
}

class SessionActiveController
    extends AutoDisposeFamilyNotifier<SessionActiveUiState, String> {
  @override
  SessionActiveUiState build(String arg) {
    Future.microtask(load);
    return const SessionActiveUiState();
  }

  String get deviceId => arg;

  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearActionError: true,
    );
    final result = await ref.read(sessionUseCasesProvider).listActive();

    switch (result) {
      case Success(:final data):
        ActiveSessionDto? match;
        for (final s in data) {
          if (s.deviceId == deviceId) {
            match = s;
            break;
          }
        }
        state = state.copyWith(
          isLoading: false,
          activeSession: match,
          clearActiveSession: match == null,
          clearError: true,
        );
      case Failure_(:final failure):
        state = state.copyWith(
          isLoading: false,
          clearActiveSession: true,
          errorMessage: failure.message,
        );
    }
  }

  Future<bool> startSession() async {
    state = state.copyWith(
      isStarting: true,
      clearActionError: true,
    );
    final result = await ref.read(sessionUseCasesProvider).start(deviceId);

    switch (result) {
      case Success(:final data):
        state = state.copyWith(
          isStarting: false,
          activeSession: data.toActiveSession(),
          clearError: true,
        );
        ref.read(dataRevisionProvider.notifier).bump();
        return true;
      case Failure_(:final failure):
        state = state.copyWith(
          isStarting: false,
          actionError: _message(failure),
        );
        return false;
    }
  }

  /// Returns ended session id on success for navigation.
  Future<String?> endSession(double manualPlayCost) async {
    final session = state.activeSession;
    if (session == null) {
      state = state.copyWith(actionError: 'لا توجد جلسة نشطة.');
      return null;
    }
    if (manualPlayCost < 0) {
      state = state.copyWith(actionError: 'تكلفة اللعب يجب أن تكون 0 أو أكثر.');
      return null;
    }

    state = state.copyWith(isEnding: true, clearActionError: true);
    final result = await ref.read(sessionUseCasesProvider).end(
      session.sessionId,
      EndSessionRequest(manualPlayCost: manualPlayCost),
    );

    switch (result) {
      case Success(:final data):
        state = state.copyWith(
          isEnding: false,
          clearActiveSession: true,
        );
        ref.read(dataRevisionProvider.notifier).bump();
        return data.id;
      case Failure_(:final failure):
        state = state.copyWith(
          isEnding: false,
          actionError: _message(failure),
        );
        return null;
    }
  }

  String _message(Failure failure) {
    if (failure is ValidationFailure) {
      final first = failure.errors.values.expand((e) => e).firstOrNull;
      if (first != null && first.isNotEmpty) return first;
    }
    return failure.message;
  }
}

// `.autoDispose`: a device's session screen must reload on every fresh visit
// instead of reusing a cached state from a previous visit, which could be
// stale if the session was started/ended elsewhere since (`DEF-14`).
final sessionActiveControllerProvider = NotifierProvider.autoDispose.family<
  SessionActiveController,
  SessionActiveUiState,
  String
>(SessionActiveController.new);