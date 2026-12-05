/// Default auth REST paths. Override per app via [AuthEndpoints] in [AppCoreConfig].
abstract final class DefaultAuthPaths {
  static const login = '/api/auth/login';
  static const refresh = '/api/auth/refresh';
  static const logout = '/api/auth/logout';
  static const me = '/api/me';
}

/// JSON field names for token refresh request/response bodies.
abstract final class TokenJsonKeys {
  static const refreshTokenRequest = 'refresh_token';
  static const accessTokenResponse = 'access_token';
  static const refreshTokenResponse = 'refresh_token';
  static const accessTokenResponseCamel = 'accessToken';
  static const refreshTokenResponseCamel = 'refreshToken';
}

/// Field names inside the cached user-profile map in secure storage.
abstract final class SessionProfileFieldKeys {
  static const roleCode = 'role_code';
  static const userId = 'user_id';
  static const displayName = 'display_name';
  static const subscriptionActive = 'subscription_active';
}

/// Common API envelope keys.
abstract final class ApiEnvelopeKeys {
  static const data = 'data';
}
