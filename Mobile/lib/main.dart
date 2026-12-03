import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/gaming_feature_routes.dart';
import 'app/placeholder_screen.dart';
import 'config/gaming_center_endpoints.dart';
import 'core/config/app_core_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/theme.dart';
import 'core/translations/app_localization.dart';

/// Backend base URL (dev). `https://localhost:7157` is the HTTPS profile in
/// `Backend/API/Properties/launchSettings.json`. An Android emulator must
/// reach the host machine via `10.0.2.2` instead of `localhost`; a real
/// device needs the host's LAN IP or a deployed URL — none of those are
/// decided yet, so this stays the dev default until `TASK-029`.
///
/// Feature screens live under `lib/features/*/presentation/` (see
/// `lib/features/README.md`); this file only wires `app_core` + host config.
const _devBaseUrl = 'https://localhost:7157';

final _goRouterProvider = Provider<GoRouter>((ref) {
  return createAppRouter(
    ref: ref,
    pages: const AppRouterPages(
      splash: _SplashScreen.builder,
      login: _LoginPlaceholder.builder,
      home: _HomePlaceholder.builder,
      sessionExpired: _SessionExpiredPlaceholder.builder,
    ),
    featureRoutes: buildGamingFeatureRoutes(),
  );
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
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

class _LoginPlaceholder {
  static Widget builder(BuildContext context, GoRouterState state) =>
      const PlaceholderScreen(title: 'تسجيل الدخول');
}

class _HomePlaceholder {
  static Widget builder(BuildContext context, GoRouterState state) =>
      const PlaceholderScreen(title: 'لوحة التحكم');
}

class _SessionExpiredPlaceholder {
  static Widget builder(BuildContext context, GoRouterState state) =>
      const PlaceholderScreen(title: 'انتهت الجلسة');
}
