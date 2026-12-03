/// Keys for [flutter_secure_storage]. Never use SharedPreferences for tokens.
abstract final class SecureStorageKeys {
  static const accessToken = 'auth_access_token';
  static const refreshToken = 'auth_refresh_token';

  /// Non-sensitive profile fields only (name, role code, user id).
  static const userProfile = 'auth_user_profile';
}

/// Keys for [SharedPreferences] (non-sensitive UI prefs only).
abstract final class PreferenceKeys {
  static const themeMode = 'app_theme_mode';
  static const locale = 'app_locale';
}
