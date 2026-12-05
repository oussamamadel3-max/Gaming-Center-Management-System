// Regression test for DEF-17 ("Devices screen 'Disabled' status filter chip
// is clipped/overflows at the edge of the screen in the filter-chip row"),
// logged 2026-12-04.
//
// Root cause: the status/type filter chips were laid out in a single
// non-wrapping `Row` inside a horizontal `SingleChildScrollView`. On a
// typical phone width, the 7 chips ("الكل" + 4 statuses + 2 device types)
// do not all fit, so at rest the last chip(s) — "معطّل" (Disabled) among
// them — sit only partially inside the viewport with no indication that
// scrolling reveals the rest, which QA saw as the chip being clipped/cut
// off. Fixed by switching to a `Wrap`, so chips that do not fit on one line
// reflow onto the next line instead of being cut off at the screen edge.
//
// Updated for the HTML-matched redesign (`TASK-031`, 2026-12-04): the chip
// row now renders via the shared `GcChipsRow` widget (still backed by a
// `Wrap`, so the DEF-17 guarantee is unchanged) instead of Material
// `FilterChip`s, so this test now locates each chip by its label text
// instead of by the `FilterChip` widget type.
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
  @override
  Future<Result<List<DeviceDto>>> list(DeviceFilter filter) async =>
      const Success([]);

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
  testWidgets(
    'All status/type filter chips are fully on-screen on a narrow phone width (DEF-17 regression)',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deviceRepositoryProvider.overrideWithValue(
              _FakeDeviceRepository(),
            ),
          ],
          child: const MaterialApp(home: DevicesListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
      for (final label in ['متاح', 'مشغول', 'صيانة', 'معطّل', 'PlayStation', 'PC']) {
        final chip = find.text(label);
        expect(chip, findsOneWidget, reason: '"$label" filter chip not found');
        final rect = tester.getRect(chip);
        expect(
          rect.left,
          greaterThanOrEqualTo(0),
          reason: 'DEF-17: "$label" chip must not be clipped past the left screen edge',
        );
        expect(
          rect.right,
          lessThanOrEqualTo(screenWidth),
          reason: 'DEF-17: "$label" chip must not be clipped past the right screen edge',
        );
      }
    },
  );
}
