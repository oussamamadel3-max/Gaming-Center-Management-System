// Regression test for DEF-12 ("Operational Expenses screen loading spinner
// never resolves"), logged 2026-12-04 from a mobile QA pass, fixed the same
// day.
//
// Root cause: identical to DEF-11 — `ExpensesUiState.isLoading` defaults to
// `true`, and every state reconstruction in `ExpensesController` after the
// initial load (success, failure, category change, form error) omitted
// `isLoading: false`, so the field silently stayed `true` forever even once
// data arrived. Fixed by explicitly passing `isLoading: false` everywhere a
// "no longer loading" state is constructed.
//
// This test exercises the real production network stack —
// ExpenseRemoteDataSource -> ApiClient -> Dio — down to a fake
// HttpClientAdapter returning the exact JSON shape the live backend
// returned when queried directly during this investigation
// (`GET /api/Expenses` via curl against the real local PostgreSQL-backed
// instance, 2026-12-04), so it would have caught the original defect.
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_core/core/network/network_providers.dart';
import 'package:app_core/core/translations/src/generated/app_localizations.dart';
import 'package:app_core/features/expenses/presentation/expenses_screen.dart';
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
    'Expenses screen resolves the loading spinner once data arrives (DEF-12 regression)',
    (tester) async {
      // Exact body returned by `GET /api/Expenses` against the real local
      // backend during this investigation (2026-12-04), captured via curl.
      final backendBody = {
        'success': true,
        'message': 'تم جلب المصروفات.',
        'data': {
          'items': [
            {
              'id': '97e3851f-63a6-4f5b-a52c-581c9bd636c3',
              'centerId': '6206e814-b39f-4a0f-833b-1c7bd84a60b4',
              'category': 1,
              'amount': 4.00,
              'expenseDateTimeUtc': '2026-12-04T18:15:04.395061+00:00',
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
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ExpensesScreen(),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      expect(
        find.byType(CircularProgressIndicator),
        findsNothing,
        reason: 'DEF-12: the spinner must clear once the list resolves.',
      );
    },
  );

  testWidgets(
    'Expenses screen resolves the loading spinner to an empty state (DEF-12 regression)',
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
            home: ExpensesScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );
}
