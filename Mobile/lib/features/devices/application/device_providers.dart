import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged_list.dart';
import '../data/device_models.dart';
import '../data/device_remote_data_source.dart';
import '../data/device_repository.dart';

export '../data/device_models.dart';

final deviceRemoteDataSourceProvider = Provider<DeviceRemoteDataSource>((ref) {
  return DeviceRemoteDataSource(ref.watch(dioProvider));
});

final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  return DeviceRepositoryImpl(remote: ref.watch(deviceRemoteDataSourceProvider));
});

/// Orchestrates device list/detail mutations for presentation controllers.
class DeviceUseCases {
  DeviceUseCases(this._ref);

  final Ref _ref;

  DeviceRepository get _repo => _ref.read(deviceRepositoryProvider);

  Future<Result<List<DeviceDto>>> list(DeviceFilter filter) => _repo.list(filter);

  Future<Result<DeviceDto>> getById(String id) => _repo.getById(id);

  Future<Result<DeviceDto>> create(CreateDeviceRequest request) =>
      _repo.create(request);

  Future<Result<DeviceDto>> update(String id, UpdateDeviceRequest request) =>
      _repo.update(id, request);

  Future<Result<DeviceDto>> changeStatus(
    String id,
    ChangeDeviceStatusRequest request,
  ) => _repo.changeStatus(id, request);

  Future<Result<List<ActiveSessionDto>>> listActiveSessions() =>
      _repo.listActiveSessions();

  Future<Result<PagedList<DeviceSessionDto>>> listSessionsForDevice(
    String deviceId, {
    int page = 1,
    int pageSize = 20,
  }) => _repo.listSessionsForDevice(deviceId, page: page, pageSize: pageSize);
}

final deviceUseCasesProvider = Provider<DeviceUseCases>(
  (ref) => DeviceUseCases(ref),
);
