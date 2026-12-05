import 'package:app_core/core/config/app_core_config.dart';
import 'package:app_core/core/errors/failures/failure.dart';
import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/core/session/auth_session_controller.dart';
import 'package:app_core/core/session/auth_session_state.dart';
import 'package:app_core/core/storage/secure_storage_service.dart';
import 'package:app_core/core/storage/session_storage.dart';
import 'package:app_core/core/translations/app_localization.dart';
import 'package:app_core/features/auth/application/auth_providers.dart';
import 'package:app_core/features/auth/data/auth_models.dart';
import 'package:app_core/features/auth/data/auth_repository.dart';
import 'package:app_core/features/auth/presentation/login_screen.dart';
import 'package:app_core/shared/design/gaming_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.loginResult);

  final Result<AuthUserDto> loginResult;
  int loginCalls = 0;

  @override
  Future<Result<AuthUserDto>> login({
    required String userName,
    required String password,
  }) async {
    loginCalls++;
    return loginResult;
  }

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

Widget _buildTestApp(_FakeAuthRepository repo) {
  final storage = SessionStorage(_InMemorySecureStorage());
  return ProviderScope(
    overrides: [
      sessionStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const LoginScreen(),
    ),
  );
}

void main() {
  testWidgets('Empty fields show inline required errors without calling API', (
    tester,
  ) async {
    final repo = _FakeAuthRepository(
      const Failure_(UnauthorizedFailure(message: 'invalid')),
    );
    await tester.pumpWidget(_buildTestApp(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(GcPrimaryButton));
    await tester.pumpAndSettle();

    expect(repo.loginCalls, 0);
    expect(find.text('هذا الحقل إلزامي'), findsNWidgets(2));
  });

  testWidgets('Invalid credentials show inline form error', (tester) async {
    final repo = _FakeAuthRepository(
      const Failure_(
        UnauthorizedFailure(message: 'اسم المستخدم أو كلمة المرور غير صحيحة.'),
      ),
    );
    await tester.pumpWidget(_buildTestApp(repo));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'owner1');
    await tester.enterText(fields.at(1), 'wrongpass');
    await tester.tap(find.byType(GcPrimaryButton));
    await tester.pumpAndSettle();

    expect(repo.loginCalls, 1);
    expect(find.text('اسم المستخدم أو كلمة المرور غير صحيحة.'), findsOneWidget);
  });

  testWidgets('Valid login authenticates session state', (tester) async {
    final repo = _FakeAuthRepository(
      const Success(
        AuthUserDto(
          id: 'u-1',
          userName: 'owner1',
          fullName: 'Owner One',
          centerId: 'c-1',
          isServiceProvider: false,
        ),
      ),
    );
    final storage = SessionStorage(_InMemorySecureStorage());
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appCoreConfigProvider.overrideWithValue(
            const AppCoreConfig(baseUrl: 'https://localhost:7157'),
          ),
          sessionStorageProvider.overrideWithValue(storage),
          authRepositoryProvider.overrideWithValue(repo),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            // Initialize authSessionProvider before login, matching GoRouter's startup listener.
            ref.watch(authSessionProvider);
            return MaterialApp(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const LoginScreen(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'owner1');
    await tester.enterText(fields.at(1), 'Pass123!');
    await tester.tap(find.byType(GcPrimaryButton));
    await tester.pumpAndSettle();

    expect(repo.loginCalls, 1);
    expect(
      container.read(authSessionProvider).status,
      AuthSessionStatus.authenticated,
    );
  });
}
