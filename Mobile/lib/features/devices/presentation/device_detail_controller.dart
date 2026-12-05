import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures/failure.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/sync/data_revision.dart';
import '../application/device_providers.dart';

class DeviceDetailUiState {
  const DeviceDetailUiState({
    this.isLoading = true,
    this.isSaving = false,
    this.device,
    this.activeSession,
    this.sessions = const [],
    this.errorMessage,
    this.actionError,
  });

  final bool isLoading;
  final bool isSaving;
  final DeviceDto? device;
  final ActiveSessionDto? activeSession;
  final List<DeviceSessionDto> sessions;
  final String? errorMessage;
  final String? actionError;

  double get playRevenueTotal => sessions
      .where((s) => s.status == SessionStatus.completed)
      .fold<double>(0, (sum, s) => sum + (s.manualPlayCost ?? 0));

  DeviceDetailUiState copyWith({
    bool? isLoading,
    bool? isSaving,
    DeviceDto? device,
    ActiveSessionDto? activeSession,
    bool clearActiveSession = false,
    List<DeviceSessionDto>? sessions,
    String? errorMessage,
    bool clearError = false,
    String? actionError,
    bool clearActionError = false,
  }) {
    return DeviceDetailUiState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      device: device ?? this.device,
      activeSession: clearActiveSession
          ? null
          : (activeSession ?? this.activeSession),
      sessions: sessions ?? this.sessions,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionError: clearActionError
          ? null
          : (actionError ?? this.actionError),
    );
  }
}

class DeviceDetailController
    extends AutoDisposeFamilyNotifier<DeviceDetailUiState, String> {
  @override
  DeviceDetailUiState build(String arg) {
    Future.microtask(load);
    return const DeviceDetailUiState();
  }

  String get deviceId => arg;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true, clearActionError: true);
    final useCases = ref.read(deviceUseCasesProvider);

    final deviceResult = await useCases.getById(deviceId);
    if (deviceResult is Failure_<DeviceDto>) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: deviceResult.failure.message,
      );
      return;
    }

    final device = (deviceResult as Success<DeviceDto>).data;
    final activeResult = await useCases.listActiveSessions();
    final sessionsResult = await useCases.listSessionsForDevice(deviceId);

    ActiveSessionDto? active;
    if (activeResult is Success<List<ActiveSessionDto>>) {
      for (final s in activeResult.data) {
        if (s.deviceId == deviceId) {
          active = s;
          break;
        }
      }
    }

    final sessions = sessionsResult is Success<List<DeviceSessionDto>>
        ? sessionsResult.data
        : const <DeviceSessionDto>[];

    state = state.copyWith(
      isLoading: false,
      device: device,
      activeSession: active,
      clearActiveSession: active == null,
      sessions: sessions,
      clearError: true,
    );
  }

  Future<bool> updateDevice({
    required String name,
    required DeviceType type,
    required double hourlyRate,
  }) async {
    state = state.copyWith(isSaving: true, clearActionError: true);
    final result = await ref
        .read(deviceUseCasesProvider)
        .update(
          deviceId,
          UpdateDeviceRequest(
            name: name.trim(),
            deviceType: type,
            indicativeHourlyRate: hourlyRate,
          ),
        );

    switch (result) {
      case Success(:final data):
        state = state.copyWith(isSaving: false, device: data);
        ref.read(dataRevisionProvider.notifier).bump();
        return true;
      case Failure_(:final failure):
        state = state.copyWith(isSaving: false, actionError: _message(failure));
        return false;
    }
  }

  Future<bool> changeStatus(DeviceStatus status) async {
    if (status == DeviceStatus.busy) {
      state = state.copyWith(
        actionError: 'لا يمكن تعيين الحالة مشغول يدوياً — ابدأ جلسة لعب.',
      );
      return false;
    }

    state = state.copyWith(isSaving: true, clearActionError: true);
    final result = await ref
        .read(deviceUseCasesProvider)
        .changeStatus(deviceId, ChangeDeviceStatusRequest(status: status));

    switch (result) {
      case Success(:final data):
        state = state.copyWith(isSaving: false, device: data);
        ref.read(dataRevisionProvider.notifier).bump();
        return true;
      case Failure_(:final failure):
        state = state.copyWith(isSaving: false, actionError: _message(failure));
        return false;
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

// `.autoDispose`: a device's detail screen must reload on every fresh
// visit instead of reusing a cached state from a previous visit, which
// could be stale if a session started/ended elsewhere since (`DEF-15`).
final deviceDetailControllerProvider = NotifierProvider.autoDispose.family<
  DeviceDetailController,
  DeviceDetailUiState,
  String
>(DeviceDetailController.new);
