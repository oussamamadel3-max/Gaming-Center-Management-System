import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/account_navigation.dart';
import 'app/gaming_feature_routes.dart';
import 'config/gaming_center_endpoints.dart';
import 'core/config/app_core_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/theme.dart';
import 'shared/design/gaming_design.dart';
import 'core/translations/app_localization.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/session_expired_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';

/// Backend base URL (dev). Prefer the HTTP launch profile
/// (`http://localhost:5012`) so desktop/web clients avoid the ASP.NET
/// development HTTPS certificate trust prompt. HTTPS remains available at
/// `https://localhost:7157`.
///
/// Override at launch with `--dart-define=API_BASE_URL=http://HOST:5012`:
/// - Android emulator: `http://10.0.2.2:5012`
/// - Physical Android device on the same LAN: host machine IPv4, e.g.
///   `http://192.168.1.100:5012` (Backend must bind `0.0.0.0:5012`)
///
/// Feature screens live under `lib/features/*/presentation/` (see
/// `lib/features/README.md`); this file only wires `app_core` + host config.
const _devBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:5012',
);

final _goRouterProvider = Provider<GoRouter>((ref) {
  return createAppRouter(
    ref: ref,
    pages: const AppRouterPages(
      splash: _SplashScreen.builder,
      login: LoginScreen.builder,
      home: DashboardScreen.builder,
      sessionExpired: SessionExpiredScreen.builder,
    ),
    featureRoutes: buildGamingFeatureRoutes(),
    sessionRedirect: accountSessionRedirect,
  );
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter web paints to canvas by default; force the semantics tree so
  // browser automation / a11y tools can drive forms during local E2E.
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  final sharedPreferences = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        appCoreConfigProvider.overrideWithValue(
          AppCoreConfig(
            baseUrl: _devBaseUrl,
            auth: const AuthEndpoints(
              login: GamingCenterEndpoints.authLogin,
              refresh: GamingCenterEndpoints.authRefresh,
              logout: GamingCenterEndpoints.authLogout,
              me: GamingCenterEndpoints.authMe,
            ),
            // Backend's RefreshRequest binds camelCase "refreshToken", not
            // app_core's snake_case default.
            refreshRequestBody: (token) => {'refreshToken': token},
          ),
        ),
      ],
      child: const GamingCenterApp(),
    ),
  );
}

class GamingCenterApp extends ConsumerWidget {
  const GamingCenterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_goRouterProvider);
    final themeMode = ref.watch(resolvedThemeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Gaming Center',
      debugShowCheckedModeBanner: false,
      theme: gamingCenterTheme(),
      darkTheme: gamingCenterTheme(),
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}

class _SplashScreen {
  static Widget builder(BuildContext context, GoRouterState state) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
