// Regression test for DEF-11 ("Purchases screen loading spinner never
// resolves"), logged 2026-12-04 from a mobile QA pass, fixed the same day.
//
// Root cause: `PurchasesUiState.isLoading` defaults to `true`, and every
// state reconstruction in `PurchasesController` after the initial load
// (success, failure, search change, form error) omitted `isLoading: false`,
// so the field silently stayed `true` forever even once data arrived — the
// loading spinner never cleared regardless of a correct, fast backend
// response. Fixed by explicitly passing `isLoading: false` everywhere a
// "no longer loading" state is constructed.
//
// This test exercises the real production network stack —
// PurchaseRemoteDataSource -> ApiClient -> Dio — down to a fake
// HttpClientAdapter returning the exact JSON shape the live backend
// returned when queried directly during this investigation
// (`GET /api/Purchases` via curl against the real local PostgreSQL-backed
// instance, 2026-12-04), so it would have caught the original defect.
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_core/core/network/network_providers.dart';
import 'package:app_core/core/translations/src/generated/app_localizations.dart';
import 'package:app_core/features/purchases/presentation/purchases_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.bodyJson);
  final Object bodyJson;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = utf8.encode(jsonEncode(bodyJson));
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  testWidgets(
    'Purchases screen resolves the loading spinner once data arrives (DEF-11 regression)',
    (tester) async {
      // Exact body returned by `GET /api/Purchases` against the real local
      // backend during this investigation (2026-12-04), captured via curl.
      final backendBody = {
        'success': true,
        'message': 'تم جلب المشتريات.',
        'data': {
          'items': [
            {
              'id': 'a15837f6-3c91-4745-b7df-9c579f22a273',
              'centerId': '6206e814-b39f-4a0f-833b-1c7bd84a60b4',
              'itemName': 'Sugar',
              'category': 5,
              'totalPaidAmount': 10.00,
              'purchaseDateTimeUtc': '2026-12-04T18:15:51.615839+00:00',
              'description': null,
            },
          ],
          'page': 1,
          'pageSize': 20,
          'totalCount': 1,
          'totalPages': 1,
          'hasNextPage': false,
        },
      };

      final dio = Dio(BaseOptions(baseUrl: 'http://fake.local'))
        ..httpClientAdapter = _FakeAdapter(backendBody);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [dioProvider.overrideWithValue(dio)],
          child: const MaterialApp(
            // Mirrors main.dart's real MaterialApp wiring so intl's locale
            // data is initialized the same way it is in production.
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PurchasesScreen(),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      expect(
        find.byType(CircularProgressIndicator),
        findsNothing,
        reason: 'DEF-11: the spinner must clear once the list resolves.',
      );
      expect(find.text('Sugar'), findsOneWidget);
    },
  );

  testWidgets(
    'Purchases screen resolves the loading spinner to an empty state (DEF-11 regression)',
    (tester) async {
      final dio = Dio(BaseOptions(baseUrl: 'http://fake.local'))
        ..httpClientAdapter = _FakeAdapter({
          'success': true,
          'data': {
            'items': <Object>[],
            'page': 1,
            'pageSize': 20,
            'totalCount': 0,
            'totalPages': 0,
            'hasNextPage': false,
          },
        });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [dioProvider.overrideWithValue(dio)],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PurchasesScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('لا مشتريات'), findsOneWidget);
    },
  );
}
