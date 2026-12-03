import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/app_core_config.dart';
import '../session/auth_session_controller.dart';
import 'app_routes.dart';
import 'guards/auth_guard.dart';
import 'guards/role_guard.dart';

/// Host-app pages. Keep feature screens in the app, not in this package.
class AppRouterPages {
  const AppRouterPages({
    required this.splash,
    required this.login,
    required this.home,
    required this.sessionExpired,
    this.permissionDenied,
  });

  final GoRouterWidgetBuilder splash;
  final GoRouterWidgetBuilder login;
  final GoRouterWidgetBuilder home;
  final GoRouterWidgetBuilder sessionExpired;
  final GoRouterWidgetBuilder? permissionDenied;
}

/// Builds GoRouter. Call from a Riverpod `Provider` in the host app.
GoRouter createAppRouter({
  required Ref ref,
  required AppRouterPages pages,
  List<RouteBase> featureRoutes = const [],
  String initialLocation = AppRoutes.splash,
}) {
  final refreshListenable = GoRouterRefreshNotifier(ref);
  final config = ref.read(appCoreConfigProvider);

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final path = state.matchedLocation;
      final session = ref.read(authSessionProvider);

      final authRedirect = authGuardRedirect(session, path);
      if (authRedirect != null) return authRedirect;

      if (!roleGuardAllows(
        roleCode: session.roleCode,
        path: path,
        allows: config.roleAllows,
      )) {
        return AppRoutes.permissionDenied;
      }

      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: pages.splash),
      GoRoute(path: AppRoutes.login, builder: pages.login),
      GoRoute(path: AppRoutes.sessionExpired, builder: pages.sessionExpired),
      if (pages.permissionDenied != null)
        GoRoute(
          path: AppRoutes.permissionDenied,
          builder: pages.permissionDenied!,
        ),
      GoRoute(
        path: AppRoutes.home,
        builder: pages.home,
        routes: featureRoutes,
      ),
    ],
  );
}

/// Re-evaluates redirects when [authSessionProvider] changes.
class GoRouterRefreshNotifier extends ChangeNotifier {
  GoRouterRefreshNotifier(Ref ref) {
    ref.listen(authSessionProvider, (_, _) => notifyListeners());
  }
}
