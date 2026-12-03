import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import 'device_models.dart';

/// Remote data source for `/api/Devices*` and session helpers used by devices.
class DeviceRemoteDataSource extends ApiClient {
  DeviceRemoteDataSource(super.dio);

  Future<Result<List<DeviceDto>>> list(DeviceFilter filter) {
    return get<List<DeviceDto>>(
      GamingCenterEndpoints.devices,
      queryParameters: filter.toQuery(),
      parser: (json) {
        final list = json is List ? json : const [];
        return list
            .whereType<Map>()
            .map((e) => DeviceDto.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }

  Future<Result<DeviceDto>> getById(String id) {
    return get<DeviceDto>(
      GamingCenterEndpoints.device(id),
      parser: (json) =>
          DeviceDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<DeviceDto>> create(CreateDeviceRequest request) {
    return post<DeviceDto>(
      GamingCenterEndpoints.devices,
      data: request.toJson(),
      parser: (json) =>
          DeviceDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<DeviceDto>> update(String id, UpdateDeviceRequest request) {
    return put<DeviceDto>(
      GamingCenterEndpoints.device(id),
      data: request.toJson(),
      parser: (json) =>
          DeviceDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<DeviceDto>> changeStatus(
    String id,
    ChangeDeviceStatusRequest request,
  ) {
    return patch<DeviceDto>(
      GamingCenterEndpoints.deviceStatus(id),
      data: request.toJson(),
      parser: (json) =>
          DeviceDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }

  Future<Result<List<ActiveSessionDto>>> listActiveSessions() {
    return get<List<ActiveSessionDto>>(
      GamingCenterEndpoints.sessionsActive,
      parser: (json) {
        final list = json is List ? json : const [];
        return list
            .whereType<Map>()
            .map((e) => ActiveSessionDto.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }

  Future<Result<List<DeviceSessionDto>>> listSessionsForDevice(String deviceId) {
    return get<List<DeviceSessionDto>>(
      GamingCenterEndpoints.sessions,
      queryParameters: {'deviceId': deviceId},
      parser: (json) {
        final list = json is List ? json : const [];
        return list
            .whereType<Map>()
            .map((e) => DeviceSessionDto.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }
}
