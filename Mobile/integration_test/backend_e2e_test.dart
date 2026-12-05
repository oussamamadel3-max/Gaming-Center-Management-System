import 'dart:convert';

import 'package:app_core/app/gaming_feature_routes.dart';
import 'package:app_core/config/gaming_center_endpoints.dart';
import 'package:app_core/core/config/app_core_config.dart';
import 'package:app_core/core/router/app_router.dart';
import 'package:app_core/core/theme/theme.dart';
import 'package:app_core/core/translations/app_localization.dart';
import 'package:app_core/core/translations/src/locale_provider.dart';
import 'package:app_core/features/auth/presentation/login_screen.dart';
import 'package:app_core/features/auth/presentation/session_expired_screen.dart';
import 'package:app_core/features/dashboard/presentation/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Live Flutter UI ↔ Backend E2E (`TASK-029`) + non-UTC clock check (`TASK-014`).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const apiBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:5012',
  );

  late String ownerUser;
  late String ownerPass;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});

    final providerLogin = await http.post(
      Uri.parse('$apiBase/api/Auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userName': 'provider',
        'password': 'ChangeMe!Provider1',
      }),
    );
    expect(providerLogin.statusCode, 200, reason: providerLogin.body);
    final providerToken =
        (jsonDecode(providerLogin.body) as Map)['data']['accessToken']
            as String;

    final suffix = DateTime.now().millisecondsSinceEpoch.toRadixString(16);
    ownerUser = 'owner_e2e_$suffix';
    ownerPass = 'Owner!E2ePass123';

    final provision = await http.post(
      Uri.parse('$apiBase/api/Centers/provision'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $providerToken',
      },
      body: jsonEncode({
        'centerName': 'E2E Center $suffix',
        'ownerUserName': ownerUser,
        'ownerPassword': ownerPass,
        'ownerFullName': 'E2E Owner',
        'ownerEmail': null,
      }),
    );
    expect(provision.statusCode, anyOf(200, 201), reason: provision.body);
  });

  testWidgets('login reaches dashboard against live backend', (tester) async {
    expect(
      DateTime.now().timeZoneOffset,
      isNot(Duration.zero),
      reason: 'Host timezone must be non-UTC for TASK-014 (NFR-012)',
    );

    final prefs = await SharedPreferences.getInstance();
    final goRouterProvider = Provider<GoRouter>((ref) {
      return createAppRouter(
        ref: ref,
        pages: const AppRouterPages(
          splash: _Splash.builder,
          login: LoginScreen.builder,
          home: DashboardScreen.builder,
          sessionExpired: SessionExpiredScreen.builder,
        ),
        featureRoutes: buildGamingFeatureRoutes(),
        initialLocation: '/login',
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appCoreConfigProvider.overrideWithValue(
            AppCoreConfig(
              baseUrl: apiBase,
              auth: const AuthEndpoints(
                login: GamingCenterEndpoints.authLogin,
                refresh: GamingCenterEndpoints.authRefresh,
                logout: GamingCenterEndpoints.authLogout,
                me: GamingCenterEndpoints.authMe,
              ),
              refreshRequestBody: (token) => {'refreshToken': token},
            ),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            final router = ref.watch(goRouterProvider);
            return MaterialApp.router(
              theme: AppTheme.light,
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('مركز الألعاب'), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), ownerUser);
    await tester.enterText(fields.at(1), ownerPass);
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 15));

    expect(find.text('لوحة التحكم'), findsOneWidget);
  });
}

class _Splash {
  static Widget builder(BuildContext context, GoRouterState state) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
