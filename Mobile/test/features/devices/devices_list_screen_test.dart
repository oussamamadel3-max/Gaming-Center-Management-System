import 'package:app_core/core/errors/failures/failure.dart';
import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/core/network/paged_list.dart';
import 'package:app_core/features/devices/application/device_providers.dart';
import 'package:app_core/features/devices/data/device_repository.dart';
import 'package:app_core/features/devices/presentation/devices_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Result<DeviceDto> _unusedDevice() =>
    const Failure_<DeviceDto>(UnexpectedFailure(message: 'n/a'));

class _FakeDeviceRepository implements DeviceRepository {
  _FakeDeviceRepository({this.devices = const []});

  final List<DeviceDto> devices;

  @override
  Future<Result<List<DeviceDto>>> list(DeviceFilter filter) async =>
      Success(devices);

  @override
  Future<Result<DeviceDto>> getById(String id) async => _unusedDevice();

  @override
  Future<Result<DeviceDto>> create(CreateDeviceRequest request) async =>
      _unusedDevice();

  @override
  Future<Result<DeviceDto>> update(
    String id,
    UpdateDeviceRequest request,
  ) async => _unusedDevice();

  @override
  Future<Result<DeviceDto>> changeStatus(
    String id,
    ChangeDeviceStatusRequest request,
  ) async => _unusedDevice();

  @override
  Future<Result<List<ActiveSessionDto>>> listActiveSessions() async =>
      const Success([]);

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
}

void main() {
  testWidgets('Empty devices list shows guidance and add action', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceRepositoryProvider.overrideWithValue(_FakeDeviceRepository()),
        ],
        child: const MaterialApp(home: DevicesListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('لا توجد أجهزة مضافة بعد'), findsOneWidget);
    expect(find.text('إضافة جهاز'), findsWidgets);
  });

  testWidgets('Device row shows name, type, status, and USD rate', (tester) async {
    final devices = [
      DeviceDto(
        id: 'd1',
        centerId: 'c1',
        name: 'PS-Front',
        deviceType: DeviceType.playStation,
        indicativeHourlyRate: 2.5,
        status: DeviceStatus.available,
        createdAtUtc: DateTime.utc(2026, 12, 1),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceRepositoryProvider.overrideWithValue(
            _FakeDeviceRepository(devices: devices),
          ),
        ],
        child: const MaterialApp(home: DevicesListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PS-Front'), findsOneWidget);
    // FilterChip + status chip both show "متاح".
    expect(find.text('متاح'), findsWidgets);
    expect(find.textContaining('\$'), findsOneWidget);
  });
}
