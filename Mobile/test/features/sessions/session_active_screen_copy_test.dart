// Regression test for DEF-18 ("End-session screen leaks an internal
// requirement ID to the end user"), logged 2026-12-04.
//
// Root cause: the manual-cost field's helper text in
// `SessionActiveScreen.build()` was the literal string
// 'أدخل تكلفة اللعب النهائية (USD) — إدخال يدوي (`BR-006`).', which embeds
// the internal SRS business-rule identifier `BR-006` directly in
// user-facing copy. Fixed by removing the identifier from the displayed
// string (the rule itself — manual, non-formula-driven pricing — is kept
// verbatim in code; only the internal ID is gone from what the user sees).
import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/features/sessions/application/session_providers.dart';
import 'package:app_core/features/sessions/data/session_repository.dart';
import 'package:app_core/features/sessions/presentation/session_active_screen.dart';
import 'package:flutter/material.dart';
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

void main() {
  testWidgets(
    'End-session manual-cost helper text never shows the internal BR-006 requirement ID (DEF-18 regression)',
    (tester) async {
      const deviceId = 'd1';
      final repo = _FakeSessionRepository([
        ActiveSessionDto(
          sessionId: 'sess-1',
          deviceId: deviceId,
          deviceName: 'PS-1',
          deviceType: DeviceType.playStation,
          startTimeUtc: DateTime.now().toUtc(),
          serverUtcNow: DateTime.now().toUtc(),
          indicativeHourlyRate: 2.5,
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sessionRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: SessionActiveScreen(deviceId: deviceId)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('BR-006'), findsNothing);
    },
  );
}
