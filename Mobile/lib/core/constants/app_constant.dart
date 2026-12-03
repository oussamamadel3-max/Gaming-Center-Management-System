/// Shared form-control names and JSON keys for common auth/login flows.
///
/// Use with `reactive_forms`, DTO field maps, or API request bodies.
/// Project-only keys belong in the host app (e.g. `lib/core/constants/`).
abstract final class AppConstant {
  AppConstant._();

  // ── Credentials ────────────────────────────────────────────────────────────
  static const username = 'username';
  static const email = 'email';
  static const password = 'password';
  static const confirmPassword = 'confirmPassword';

  // ── Multi-tenant / organization (optional login fields) ───────────────────
  static const providerId = 'providerId';
  static const organizationId = 'organizationId';
  static const tenantId = 'tenantId';

  // ── Common auth response / profile keys (non-session storage) ─────────────
  static const accessToken = 'access_token';
  static const refreshToken = 'refresh_token';
  static const rememberMe = 'remember_me';
}
