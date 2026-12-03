import '../../session/auth_session_state.dart';
import '../app_routes.dart';

/// Auth-driven navigation. The only redirect for session status.
String? authGuardRedirect(AuthSessionState session, String currentPath) {
  final isAuthRoute = currentPath == AppRoutes.login;
  final isSplash = currentPath == AppRoutes.splash;

  return switch (session.status) {
    AuthSessionStatus.unknown => isSplash ? null : AppRoutes.splash,
    AuthSessionStatus.unauthenticated =>
      isAuthRoute ? null : AppRoutes.login,
    AuthSessionStatus.sessionExpired =>
      currentPath == AppRoutes.sessionExpired ? null : AppRoutes.sessionExpired,
    AuthSessionStatus.authenticated =>
      (isAuthRoute || isSplash) ? AppRoutes.home : null,
  };
}
