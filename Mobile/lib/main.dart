import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/account_navigation.dart';
import 'app/gaming_feature_routes.dart';
import 'config/flavor_base_url.dart';
import 'config/gaming_center_endpoints.dart';
import 'core/config/app_core_config.dart';
import 'core/router/app_router.dart';
import 'core/sync/live_hub_host.dart';
import 'core/theme/theme.dart';
import 'shared/design/gaming_design.dart';
import 'core/translations/app_localization.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/session_expired_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';

/// Android flavors set this from resources. Tests and other targets use the
/// local default unless `--dart-define=API_BASE_URL=...` is passed at build time.
Future<String> _resolveBaseUrl() => resolveApiBaseUrl();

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
  final baseUrl = await _resolveBaseUrl();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        appCoreConfigProvider.overrideWithValue(
          AppCoreConfig(
            baseUrl: baseUrl,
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
      builder: (context, child) => LiveHubHost(
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}

class _SplashScreen {
  static Widget builder(BuildContext context, GoRouterState state) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
