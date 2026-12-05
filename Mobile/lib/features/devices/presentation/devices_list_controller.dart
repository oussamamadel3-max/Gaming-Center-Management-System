import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures/failure.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/sync/data_revision.dart';
import '../application/device_providers.dart';

class DevicesListUiState {
  const DevicesListUiState({
    this.isLoading = false,
    this.isRefreshing = false,
    this.devices = const [],
    this.activeByDeviceId = const {},
    this.statusFilter,
    this.typeFilter,
    this.search = '',
    this.errorMessage,
    this.actionError,
    this.isSaving = false,
  });

  final bool isLoading;
  final bool isRefreshing;
  final List<DeviceDto> devices;
  final Map<String, ActiveSessionDto> activeByDeviceId;
  final DeviceStatus? statusFilter;
  final DeviceType? typeFilter;
  final String search;
  final String? errorMessage;
  final String? actionError;
  final bool isSaving;

  bool get hasActiveFilters =>
      statusFilter != null || typeFilter != null || search.trim().isNotEmpty;

  DevicesListUiState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    List<DeviceDto>? devices,
    Map<String, ActiveSessionDto>? activeByDeviceId,
    DeviceStatus? statusFilter,
    bool clearStatusFilter = false,
    DeviceType? typeFilter,
    bool clearTypeFilter = false,
    String? search,
    String? errorMessage,
    bool clearError = false,
    String? actionError,
    bool clearActionError = false,
    bool? isSaving,
  }) {
    return DevicesListUiState(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      devices: devices ?? this.devices,
      activeByDeviceId: activeByDeviceId ?? this.activeByDeviceId,
      statusFilter: clearStatusFilter
          ? null
          : (statusFilter ?? this.statusFilter),
      typeFilter: clearTypeFilter ? null : (typeFilter ?? this.typeFilter),
      search: search ?? this.search,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionError: clearActionError
          ? null
          : (actionError ?? this.actionError),
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

class DevicesListController extends Notifier<DevicesListUiState> {
  @override
  DevicesListUiState build() {
    Future.microtask(load);
    return const DevicesListUiState(isLoading: true);
  }

  DeviceFilter get _filter => DeviceFilter(
    status: state.statusFilter,
    deviceType: state.typeFilter,
    search: state.search,
  );

  Future<void> load({bool refresh = false}) async {
    state = state.copyWith(
      isLoading: !refresh && state.devices.isEmpty,
      isRefreshing: refresh,
      clearError: true,
      clearActionError: true,
    );

    final useCases = ref.read(deviceUseCasesProvider);
    final devicesResult = await useCases.list(_filter);
    final activeResult = await useCases.listActiveSessions();

    if (devicesResult is Failure_<List<DeviceDto>>) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: devicesResult.failure.message,
      );
      return;
    }

    final devices = (devicesResult as Success<List<DeviceDto>>).data;
    final activeMap = <String, ActiveSessionDto>{};
    if (activeResult is Success<List<ActiveSessionDto>>) {
      for (final s in activeResult.data) {
        activeMap[s.deviceId] = s;
      }
    }

    state = state.copyWith(
      isLoading: false,
      isRefreshing: false,
      devices: devices,
      activeByDeviceId: activeMap,
      clearError: true,
    );
  }

  void setSearch(String value) {
    state = state.copyWith(search: value);
  }

  Future<void> applySearch() => load(refresh: true);

  void setStatusFilter(DeviceStatus? status) {
    state = status == null
        ? state.copyWith(clearStatusFilter: true)
        : state.copyWith(statusFilter: status);
    load(refresh: true);
  }

  void setTypeFilter(DeviceType? type) {
    state = type == null
        ? state.copyWith(clearTypeFilter: true)
        : state.copyWith(typeFilter: type);
    load(refresh: true);
  }

  void clearFilters() {
    state = state.copyWith(
      clearStatusFilter: true,
      clearTypeFilter: true,
      search: '',
    );
    load(refresh: true);
  }

  Future<bool> createDevice({
    required String name,
    required DeviceType type,
    required double hourlyRate,
    required DeviceStatus status,
    required String requiredFieldMessage,
    required String invalidRateMessage,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(actionError: requiredFieldMessage);
      return false;
    }
    if (hourlyRate < 0) {
      state = state.copyWith(actionError: invalidRateMessage);
      return false;
    }

    state = state.copyWith(isSaving: true, clearActionError: true);
    final result = await ref
        .read(deviceUseCasesProvider)
        .create(
          CreateDeviceRequest(
            name: trimmed,
            deviceType: type,
            indicativeHourlyRate: hourlyRate,
            status: status,
          ),
        );

    switch (result) {
      case Success():
        state = state.copyWith(isSaving: false);
        ref.read(dataRevisionProvider.notifier).bump();
        await load(refresh: true);
        return true;
      case Failure_(:final failure):
        state = state.copyWith(
          isSaving: false,
          actionError: _message(failure),
        );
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

final devicesListControllerProvider =
    NotifierProvider<DevicesListController, DevicesListUiState>(
      DevicesListController.new,
    );
