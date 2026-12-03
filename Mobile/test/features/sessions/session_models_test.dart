import 'package:app_core/features/sessions/data/session_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ActiveSessionDto elapsed advances from StartTimeUtc + ServerUtcNow', () {
    final start = DateTime.utc(2026, 12, 3, 10);
    final server = DateTime.utc(2026, 12, 3, 10, 2);
    final synced = DateTime.utc(2026, 12, 3, 10, 2);
    final session = ActiveSessionDto(
      sessionId: 's1',
      deviceId: 'd1',
      deviceName: 'PS-1',
      deviceType: DeviceType.playStation,
      startTimeUtc: start,
      serverUtcNow: server,
      indicativeHourlyRate: 2,
      syncedAtLocalUtc: synced,
    );

    expect(session.elapsedAtSync.inMinutes, 2);
    expect(
      session.elapsedAt(synced.add(const Duration(seconds: 30))).inSeconds,
      150,
    );
  });
}
