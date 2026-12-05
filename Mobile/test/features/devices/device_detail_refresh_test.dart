// Regression test for DEF-15 ("Device Detail screen shows a stale
// 'Available'/'Start Session' status after a session was started on the
// device elsewhere, until a manual refresh"), logged 2026-12-04.
//
// Root cause: identical to DEF-14 — `deviceDetailControllerProvider` is a
// plain `NotifierProvider.family` (not `.autoDispose`), so its state is
// cached for the lifetime of the app's `ProviderContainer`. Leaving and
// reopening the Device Detail screen for the same device reuses the SAME
// cached state instead of rebuilding, so a session started elsewhere never
// shows up until the user pulls to refresh. Fixed by making the provider
// `.autoDispose`.
import 'package:app_core/core/errors/failures/failure.dart';
import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/core/network/paged_list.dart';
import 'package:app_core/features/devices/application/device_providers.dart';
import 'package:app_core/features/devices/data/device_repository.dart';
import 'package:app_core/features/devices/presentation/device_detail_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Result<DeviceDto> _unused() =>
    const Failure_<DeviceDto>(UnexpectedFailure(message: 'n/a'));

class _FakeDeviceRepository implements DeviceRepository {
  _FakeDeviceRepository({required this.device});

  final DeviceDto device;
  List<ActiveSessionDto> activeSessions = const [];

  @override
  Future<Result<DeviceDto>> getById(String id) async => Success(device);

  @override
  Future<Result<List<ActiveSessionDto>>> listActiveSessions() async =>
      Success(activeSessions);

  @override
  Future<Result<PagedList<DeviceSessionDto>>> listSessionsForDevice(
    String deviceId, {
    int page = 1,
    int pageSize = 20,
  }) async => const Success(
    PagedList(
      items: [],
      page: 1,
      pageSize: 20,
      totalCount: 0,
      totalPages: 0,
      hasNextPage: false,
    ),
  );

  @override
  Future<Result<List<DeviceDto>>> list(DeviceFilter filter) async =>
      Success([device]);

  @override
  Future<Result<DeviceDto>> create(CreateDeviceRequest request) async =>
      _unused();

  @override
  Future<Result<DeviceDto>> update(String id, UpdateDeviceRequest request) async =>
      _unused();

  @override
  Future<Result<DeviceDto>> changeStatus(
    String id,
    ChangeDeviceStatusRequest request,
  ) async => _unused();
}

void main() {
  test(
    'Reopening device detail after a session starts elsewhere shows it, without a manual refresh (DEF-15 regression)',
    () async {
      const deviceId = 'd1';
      final device = DeviceDto(
        id: deviceId,
        centerId: 'c1',
        name: 'PS-1',
        deviceType: DeviceType.playStation,
        indicativeHourlyRate: 2.5,
        status: DeviceStatus.available,
        createdAtUtc: DateTime.utc(2026, 12, 1),
      );
      final repo = _FakeDeviceRepository(device: device);

      final container = ProviderContainer(
        overrides: [deviceRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final sub1 = container.listen(
        deviceDetailControllerProvider(deviceId),
        (prev, next) {},
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        container.read(deviceDetailControllerProvider(deviceId)).activeSession,
        isNull,
      );
      sub1.close();

      // A session starts on this device elsewhere while the user is away.
      repo.activeSessions = [
        ActiveSessionDto(
          sessionId: 'sess-1',
          deviceId: deviceId,
          deviceName: device.name,
          deviceType: device.deviceType,
          startTimeUtc: DateTime.now().toUtc(),
          serverUtcNow: DateTime.now().toUtc(),
          indicativeHourlyRate: device.indicativeHourlyRate,
        ),
      ];

      await Future<void>.delayed(const Duration(milliseconds: 20));

      final sub2 = container.listen(
        deviceDetailControllerProvider(deviceId),
        (prev, next) {},
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final state = container.read(deviceDetailControllerProvider(deviceId));
      sub2.close();

      expect(
        state.activeSession,
        isNotNull,
        reason:
            'DEF-15: reopening device detail must reload and show a '
            'session that started elsewhere, not reuse the stale cached '
            'state from the first visit.',
      );
    },
  );
}
