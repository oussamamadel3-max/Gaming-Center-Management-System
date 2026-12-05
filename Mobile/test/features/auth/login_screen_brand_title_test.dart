// Regression test for DEF-22 ("Login screen mixes a hardcoded Arabic app
// title with English-only l10n strings" — a narrower, Login-specific
// restatement of DEF-16's broader locale-default issue), logged 2026-12-04.
//
// Root cause: `LoginScreen.build()` rendered the brand title as the
// hardcoded literal `'مركز الألعاب'`, always Arabic regardless of the
// active locale, directly above `l10n.loginTitle`, which does follow the
// locale. Under English, the screen showed the Arabic brand name next to
// English field labels. Fixed by adding a localized `loginBrandTitle` ARB
// key (ar: 'مركز الألعاب', en: 'Gaming Center') and rendering
// `l10n.loginBrandTitle` instead of the literal, so the whole screen now
// follows one locale consistently in both directions.
//
// Updated for the HTML-matched redesign (`new-design` branch, 2026-12-04):
// the headline/sub-headline copy changed from `loginBrandTitle`/`loginTitle`
// to `loginWelcomeBack`/`loginWelcomeSubtitle` ("مرحباً بعودتك" / "Welcome
// back"), but both remain localized ARB keys rendered via `l10n.*`, so the
// DEF-22 guarantee (no hardcoded-locale text on this screen) still holds —
// this test now asserts it against the new copy.
import 'package:app_core/core/errors/failures/failure.dart';
import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/core/session/auth_session_controller.dart';
import 'package:app_core/core/storage/secure_storage_service.dart';
import 'package:app_core/core/storage/session_storage.dart';
import 'package:app_core/core/translations/app_localization.dart';
import 'package:app_core/features/auth/application/auth_providers.dart';
import 'package:app_core/features/auth/data/auth_models.dart';
import 'package:app_core/features/auth/data/auth_repository.dart';
import 'package:app_core/features/auth/presentation/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.loginResult);
  final Result<AuthUserDto> loginResult;

  @override
  Future<Result<AuthUserDto>> login({
    required String userName,
    required String password,
  }) async => loginResult;

  @override
  Future<Result<void>> logout() async => const Success(null);

  @override
  Future<Result<AuthUserDto>> getCurrentUser() async => loginResult;
}

class _InMemorySecureStorage extends SecureStorageService {
  final Map<String, String> _data = {};

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);
}

Widget _buildTestApp(Locale locale) {
  final storage = SessionStorage(_InMemorySecureStorage());
  return ProviderScope(
    overrides: [
      sessionStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(
        _FakeAuthRepository(
          const Failure_(UnauthorizedFailure(message: 'invalid')),
        ),
      ),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const LoginScreen(),
    ),
  );
}

void main() {
  testWidgets(
    'Login welcome headline follows the Arabic locale, matching the rest of the screen (DEF-22 regression)',
    (tester) async {
      await tester.pumpWidget(_buildTestApp(const Locale('ar')));
      await tester.pumpAndSettle();

      expect(find.text('مرحباً بعودتك'), findsOneWidget);
      expect(find.text('سجّل الدخول لإدارة مركز الألعاب الخاص بك'), findsOneWidget);
    },
  );

  testWidgets(
    'Login welcome headline follows the English locale instead of staying hardcoded Arabic (DEF-22 regression)',
    (tester) async {
      await tester.pumpWidget(_buildTestApp(const Locale('en')));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Sign in to manage your gaming center'), findsOneWidget);
      expect(
        find.text('مرحباً بعودتك'),
        findsNothing,
        reason:
            'DEF-22: the welcome headline must follow the active locale, '
            'not stay hardcoded Arabic while the rest of the screen is '
            'English.',
      );
    },
  );
}
