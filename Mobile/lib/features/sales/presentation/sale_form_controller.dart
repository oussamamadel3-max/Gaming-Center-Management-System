import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures/failure.dart';
import '../../../core/errors/result/result.dart';
import 'package:app_core/shared/gaming_formatters.dart';

import '../../../core/sync/data_revision.dart';
import '../application/sale_providers.dart';

class SaleFormUiState {
  SaleFormUiState({
    this.isBootstrapping = true,
    this.isSaving = false,
    List<SaleItemRequest>? lines,
    this.gamingSessionId,
    this.activeSessions = const [],
    this.suggestionsByLine = const {},
    this.lineErrors = const {},
    this.formError,
    this.submitError,
  }) : lines = lines ?? [SaleItemRequest()];

  final bool isBootstrapping;
  final bool isSaving;
  final List<SaleItemRequest> lines;
  final String? gamingSessionId;
  final List<ActiveSessionOption> activeSessions;
  final Map<int, List<ItemSuggestionDto>> suggestionsByLine;
  final Map<int, String?> lineErrors;
  final String? formError;
  final String? submitError;

  double get runningTotal =>
      lines.fold(0, (sum, line) => sum + line.lineTotal);

  SaleFormUiState copyWith({
    bool? isBootstrapping,
    bool? isSaving,
    List<SaleItemRequest>? lines,
    String? gamingSessionId,
    bool clearSession = false,
    List<ActiveSessionOption>? activeSessions,
    Map<int, List<ItemSuggestionDto>>? suggestionsByLine,
    Map<int, String?>? lineErrors,
    String? formError,
    bool clearFormError = false,
    String? submitError,
    bool clearSubmitError = false,
  }) =>
      SaleFormUiState(
        isBootstrapping: isBootstrapping ?? this.isBootstrapping,
        isSaving: isSaving ?? this.isSaving,
        lines: lines ?? this.lines,
        gamingSessionId:
            clearSession ? null : (gamingSessionId ?? this.gamingSessionId),
        activeSessions: activeSessions ?? this.activeSessions,
        suggestionsByLine: suggestionsByLine ?? this.suggestionsByLine,
        lineErrors: lineErrors ?? this.lineErrors,
        formError: clearFormError ? null : (formError ?? this.formError),
        submitError:
            clearSubmitError ? null : (submitError ?? this.submitError),
      );
}

class SaleFormController extends Notifier<SaleFormUiState> {
  final Map<int, Timer> _suggestTimers = {};

  @override
  SaleFormUiState build() {
    Future.microtask(_bootstrap);
    ref.onDispose(() {
      for (final t in _suggestTimers.values) {
        t.cancel();
      }
    });
    return SaleFormUiState();
  }

  Future<void> _bootstrap() async {
    final sessions = await ref.read(saleUseCasesProvider).listActiveSessions();
    final list = sessions is Success<List<ActiveSessionOption>>
        ? sessions.data
        : <ActiveSessionOption>[];
    state = state.copyWith(
      isBootstrapping: false,
      activeSessions: list,
    );
  }

  void setGamingSession(String? sessionId) {
    state = sessionId == null || sessionId.isEmpty
        ? state.copyWith(clearSession: true)
        : state.copyWith(gamingSessionId: sessionId);
  }

  void addLine() {
    state = state.copyWith(
      lines: [...state.lines, SaleItemRequest()],
      clearFormError: true,
      clearSubmitError: true,
    );
  }

  void removeLine(int index) {
    if (state.lines.length <= 1) return;
    final next = List<SaleItemRequest>.from(state.lines)..removeAt(index);
    final nextSuggestions = Map<int, List<ItemSuggestionDto>>.from(
      state.suggestionsByLine,
    )..remove(index);
    final nextErrors = Map<int, String?>.from(state.lineErrors)..remove(index);
    state = state.copyWith(
      lines: next,
      suggestionsByLine: nextSuggestions,
      lineErrors: nextErrors,
      clearFormError: true,
      clearSubmitError: true,
    );
  }

  void updateLineName(int index, String value) {
    final next = List<SaleItemRequest>.from(state.lines);
    next[index].itemName = value;
    state = state.copyWith(
      lines: next,
      clearFormError: true,
      clearSubmitError: true,
    );
    _scheduleSuggest(index, value);
  }

  void applySuggestion(int index, ItemSuggestionDto suggestion) {
    final next = List<SaleItemRequest>.from(state.lines);
    next[index]
      ..itemName = suggestion.itemName
      ..category = suggestion.category;
    final nextSuggestions = Map<int, List<ItemSuggestionDto>>.from(
      state.suggestionsByLine,
    )..remove(index);
    state = state.copyWith(lines: next, suggestionsByLine: nextSuggestions);
  }

  void updateLineCategory(int index, SaleItemCategory category) {
    final next = List<SaleItemRequest>.from(state.lines);
    next[index].category = category;
    state = state.copyWith(lines: next);
  }

  void updateLineQuantity(int index, String raw) {
    final next = List<SaleItemRequest>.from(state.lines);
    next[index].quantity = int.tryParse(raw.trim()) ?? 0;
    state = state.copyWith(lines: next);
  }

  void updateLineUnitPrice(int index, String raw) {
    final next = List<SaleItemRequest>.from(state.lines);
    next[index].unitPrice = double.tryParse(raw.trim()) ?? 0;
    state = state.copyWith(lines: next);
  }

  void _scheduleSuggest(int index, String prefix) {
    _suggestTimers[index]?.cancel();
  final trimmed = prefix.trim();
    if (trimmed.isEmpty) {
      final next = Map<int, List<ItemSuggestionDto>>.from(
        state.suggestionsByLine,
      )..remove(index);
      state = state.copyWith(suggestionsByLine: next);
      return;
    }
    _suggestTimers[index] = Timer(const Duration(milliseconds: 300), () async {
      final result = await ref.read(saleUseCasesProvider).suggest(trimmed);
      if (result is Success<List<ItemSuggestionDto>>) {
        final next = Map<int, List<ItemSuggestionDto>>.from(
          state.suggestionsByLine,
        )..[index] = result.data;
        state = state.copyWith(suggestionsByLine: next);
      }
    });
  }

  bool _validate() {
    final errors = <int, String?>{};
    var formError = state.formError;

    if (state.lines.isEmpty) {
      formError = 'يجب إضافة عنصر بيع واحد على الأقل.';
    } else {
      formError = null;
    }

    for (var i = 0; i < state.lines.length; i++) {
      final line = state.lines[i];
      if (line.itemName.trim().isEmpty) {
        errors[i] = 'اسم المادة مطلوب.';
      } else if (line.quantity <= 0) {
        errors[i] = 'الكمية يجب أن تكون أكبر من صفر.';
      } else if (line.unitPrice < 0) {
        errors[i] = 'سعر الوحدة يجب ألا يكون سالباً.';
      }
    }

    state = state.copyWith(
      lineErrors: errors,
      formError: formError,
      clearSubmitError: true,
    );
    return errors.isEmpty && formError == null;
  }

  Future<bool> submit() async {
    if (!_validate()) return false;

    state = state.copyWith(isSaving: true, clearSubmitError: true);
    final request = CreateSaleRequest(
      gamingSessionId: state.gamingSessionId,
      items: state.lines,
    );
    final result = await ref.read(saleUseCasesProvider).create(request);

    switch (result) {
      case Success():
        state = state.copyWith(isSaving: false);
        ref.read(dataRevisionProvider.notifier).bump();
        return true;
      case Failure_(:final failure):
        state = state.copyWith(
          isSaving: false,
          submitError: _failureMessage(failure),
        );
        return false;
    }
  }

  String _failureMessage(Failure failure) {
    if (failure is ValidationFailure) {
      final first = failure.errors.values.expand((e) => e).firstOrNull;
      if (first != null && first.isNotEmpty) return first;
    }
    return failure.message;
  }
}

final saleFormControllerProvider =
    NotifierProvider<SaleFormController, SaleFormUiState>(
      SaleFormController.new,
    );