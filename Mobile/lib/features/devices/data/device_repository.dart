import '../../../core/errors/result/result.dart';
import '../../../core/network/paged_list.dart';
import 'device_models.dart';
import 'device_remote_data_source.dart';

/// Devices repository contract consumed by `features/devices/application`.
abstract interface class DeviceRepository {
  Future<Result<List<DeviceDto>>> list(DeviceFilter filter);

  Future<Result<DeviceDto>> getById(String id);

  Future<Result<DeviceDto>> create(CreateDeviceRequest request);

  Future<Result<DeviceDto>> update(String id, UpdateDeviceRequest request);

  Future<Result<DeviceDto>> changeStatus(
    String id,
    ChangeDeviceStatusRequest request,
  );

  Future<Result<List<ActiveSessionDto>>> listActiveSessions();

  Future<Result<PagedList<DeviceSessionDto>>> listSessionsForDevice(
    String deviceId, {
    int page = 1,
    int pageSize = 20,
  });
}

class DeviceRepositoryImpl implements DeviceRepository {
  DeviceRepositoryImpl({required DeviceRemoteDataSource remote})
    : _remote = remote;

  final DeviceRemoteDataSource _remote;

  @override
  Future<Result<List<DeviceDto>>> list(DeviceFilter filter) =>
      _remote.list(filter);

  @override
  Future<Result<DeviceDto>> getById(String id) => _remote.getById(id);

  @override
  Future<Result<DeviceDto>> create(CreateDeviceRequest request) =>
      _remote.create(request);

  @override
  Future<Result<DeviceDto>> update(String id, UpdateDeviceRequest request) =>
      _remote.update(id, request);

  @override
  Future<Result<DeviceDto>> changeStatus(
    String id,
    ChangeDeviceStatusRequest request,
  ) => _remote.changeStatus(id, request);

  @override
  Future<Result<List<ActiveSessionDto>>> listActiveSessions() =>
      _remote.listActiveSessions();

  @override
  Future<Result<PagedList<DeviceSessionDto>>> listSessionsForDevice(
    String deviceId, {
    int page = 1,
    int pageSize = 20,
  }) => _remote.listSessionsForDevice(deviceId, page: page, pageSize: pageSize);
}
