// Regression test for DEF-14 ("Active-session screen does not pick up a
// session started elsewhere while the screen is reopened"), logged
// 2026-12-04.
//
// Root cause: `sessionActiveControllerProvider` is a plain
// `NotifierProvider.family` (not `.autoDispose`). Its state is cached for
// the lifetime of the app's `ProviderContainer`, keyed by `deviceId` — once
// built, leaving and reopening the Session Active screen for the same
// device reuses the SAME cached state instead of rebuilding, so a session
// started elsewhere (another screen, or the API directly) between visits
// never shows up until the user pulls to refresh. Fixed by making the
// provider `.autoDispose`, so it rebuilds (and reloads) every time the
// screen is freshly mounted for that device.
import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/features/sessions/application/session_providers.dart';
import 'package:app_core/features/sessions/data/session_repository.dart';
import 'package:app_core/features/sessions/presentation/session_active_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSessionRepository implements SessionRepository {
  _FakeSessionRepository(this.activeSessions);
  List<ActiveSessionDto> activeSessions;

  @override
  Future<Result<List<ActiveSessionDto>>> listActive() async =>
      Success(activeSessions);

  @override
  Future<Result<StartSessionResponse>> start(String deviceId) =>
      throw UnimplementedError();

  @override
  Future<Result<GamingSessionDto>> end(
    String sessionId,
    EndSessionRequest request,
  ) => throw UnimplementedError();

  @override
  Future<Result<GamingSessionDto>> getById(String sessionId) =>
      throw UnimplementedError();

  @override
  Future<Result<List<SaleDto>>> listSales({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) => throw UnimplementedError();
}

ActiveSessionDto _session(String deviceId) => ActiveSessionDto(
  sessionId: 'sess-1',
  deviceId: deviceId,
  deviceName: 'PS-1',
  deviceType: DeviceType.playStation,
  startTimeUtc: DateTime.now().toUtc(),
  serverUtcNow: DateTime.now().toUtc(),
  indicativeHourlyRate: 2.5,
);

void main() {
  test(
    'Reopening the screen after a session starts elsewhere shows it, without a manual refresh (DEF-14 regression)',
    () async {
      const deviceId = 'd1';
      final repo = _FakeSessionRepository(const []);

      final container = ProviderContainer(
        overrides: [sessionRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // First visit: watch the provider (like the screen's `ref.watch`),
      // let the initial load run, then "leave the screen" by closing the
      // subscription — this is what disposing the widget does.
      final sub1 = container.listen(
        sessionActiveControllerProvider(deviceId),
        (prev, next) {},
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        container.read(sessionActiveControllerProvider(deviceId)).hasActiveSession,
        isFalse,
      );
      sub1.close();

      // A session starts elsewhere (another screen, or a direct API call)
      // while the user is away from this screen.
      repo.activeSessions = [_session(deviceId)];

      // Give autoDispose a tick to actually dispose the now-unwatched
      // provider instance.
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // Second visit: re-watch the same (deviceId) provider, as reopening
      // the screen would.
      final sub2 = container.listen(
        sessionActiveControllerProvider(deviceId),
        (prev, next) {},
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final state = container.read(sessionActiveControllerProvider(deviceId));
      sub2.close();

      expect(
        state.hasActiveSession,
        isTrue,
        reason:
            'DEF-14: reopening the screen must reload and show a session '
            'that started elsewhere, not reuse the stale cached state from '
            'the first visit.',
      );
    },
  );
}
