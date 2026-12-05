import '../config/gaming_routes.dart';
import '../core/router/app_routes.dart';
import '../core/session/auth_session_state.dart';

/// Routes an authenticated session by role and subscription window.
String? accountSessionRedirect(AuthSessionState session, String path) {
  if (!session.isAuthenticated) return null;

  final owner = session.roleCode == 'ServiceProvider';
  if (owner) {
    if (path.startsWith(GamingRoutes.accounts)) return null;
    return GamingRoutes.accounts;
  }

  final expired = !session.subscriptionActive;
  if (expired) {
    if (path == GamingRoutes.subscriptionExpired ||
        path == GamingRoutes.profile ||
        path == GamingRoutes.changePassword) {
      return null;
    }
    return GamingRoutes.subscriptionExpired;
  }

  if (path.startsWith(GamingRoutes.accounts) ||
      path == GamingRoutes.subscriptionExpired) {
    return AppRoutes.home;
  }
  return null;
}
