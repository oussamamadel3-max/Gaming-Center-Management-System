import 'package:app_core/features/devices/data/device_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DeviceDto parses numeric enums and money', () {
    final dto = DeviceDto.fromJson({
      'id': '11111111-1111-1111-1111-111111111111',
      'centerId': '22222222-2222-2222-2222-222222222222',
      'name': 'PS-1',
      'deviceType': 1,
      'indicativeHourlyRate': 3.5,
      'status': 2,
      'createdAtUtc': '2026-12-03T10:00:00+00:00',
    });

    expect(dto.name, 'PS-1');
    expect(dto.deviceType, DeviceType.playStation);
    expect(dto.status, DeviceStatus.busy);
    expect(dto.indicativeHourlyRate, 3.5);
  });

  test('ActiveSessionDto elapsed uses StartTimeUtc + ServerUtcNow skew', () {
    final start = DateTime.utc(2026, 12, 3, 10, 0, 0);
    final serverNow = DateTime.utc(2026, 12, 3, 10, 5, 30);
    final syncedLocal = DateTime.utc(2026, 12, 3, 10, 5, 30);
    final session = ActiveSessionDto(
      sessionId: 's1',
      deviceId: 'd1',
      deviceName: 'PS-1',
      deviceType: DeviceType.playStation,
      startTimeUtc: start,
      serverUtcNow: serverNow,
      indicativeHourlyRate: 2,
      syncedAtLocalUtc: syncedLocal,
    );

    expect(session.elapsedAtSync.inSeconds, 330);
    // 10 local seconds after sync → 340s elapsed.
    final later = syncedLocal.add(const Duration(seconds: 10));
    expect(session.elapsedAt(later).inSeconds, 340);
  });

  test('CreateDeviceRequest never serializes Busy as default', () {
    final json = const CreateDeviceRequest(
      name: 'PC-2',
      deviceType: DeviceType.pc,
      indicativeHourlyRate: 1.25,
    ).toJson();

    expect(json['status'], DeviceStatus.available.apiValue);
    expect(json['deviceType'], 2);
  });
}
