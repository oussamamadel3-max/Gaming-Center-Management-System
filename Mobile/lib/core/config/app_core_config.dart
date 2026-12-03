import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/auth_constants.dart';
import '../constants/network_constants.dart';
import '../network/endpoints/app_endpoints.dart';

/// Auth REST paths used by [AuthInterceptor] and login features.
class AuthEndpoints implements AuthEndpointsContract {
  const AuthEndpoints({
    this.login = DefaultAuthPaths.login,
    this.refresh = DefaultAuthPaths.refresh,
    this.logout = DefaultAuthPaths.logout,
    this.me = DefaultAuthPaths.me,
  });

  final String login;
  final String refresh;
  final String logout;
  final String me;
}

/// Keys inside the user-profile JSON stored in secure storage.
class SessionProfileKeys {
  const SessionProfileKeys({
    this.roleCode = SessionProfileFieldKeys.roleCode,
    this.userId = SessionProfileFieldKeys.userId,
    this.displayName = SessionProfileFieldKeys.displayName,
  });

  final String roleCode;
  final String userId;
  final String displayName;
}

/// App-owned check: may this [roleCode] open [path]?
/// Return `true` to allow. When null on [AppCoreConfig], every path is allowed
/// after authentication.
typedef RoleAccessCallback = bool Function(String? roleCode, String path);

/// Host-app configuration. Override [appCoreConfigProvider] in `ProviderScope`.
class AppCoreConfig {
  const AppCoreConfig({
    required this.baseUrl,
    this.auth = const AuthEndpoints(),
    this.profileKeys = const SessionProfileKeys(),
    this.connectTimeout = NetworkConstants.connectTimeout,
    this.receiveTimeout = NetworkConstants.receiveTimeout,
    this.sendTimeout = NetworkConstants.sendTimeout,
    this.defaultHeaders = NetworkConstants.defaultHeaders,
    this.refreshRequestBody,
    this.accessTokenFromRefresh,
    this.refreshTokenFromRefresh,
    this.httpClientAdapter,
    this.roleAllows,
  });

  final String baseUrl;
  final AuthEndpoints auth;
  final SessionProfileKeys profileKeys;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
  final Map<String, String> defaultHeaders;

  /// Body for POST refresh. Defaults to `{ "refresh_token": token }`.
  final Map<String, dynamic> Function(String refreshToken)? refreshRequestBody;

  /// Read access token from the refresh JSON payload (`data` unwrapped).
  final String? Function(dynamic data)? accessTokenFromRefresh;

  /// Read the rotated refresh token, if any.
  final String? Function(dynamic data)? refreshTokenFromRefresh;

  /// Optional Dio adapter (certificate pinning, custom HttpClient).
  final HttpClientAdapter? httpClientAdapter;

  /// Optional path/role gate. Unrelated paths should return true.
  final RoleAccessCallback? roleAllows;

  Map<String, dynamic> bodyForRefresh(String refreshToken) =>
      refreshRequestBody?.call(refreshToken) ??
      {TokenJsonKeys.refreshTokenRequest: refreshToken};

  String? parseAccessToken(dynamic data) {
    if (accessTokenFromRefresh != null) {
      return accessTokenFromRefresh!(data);
    }
    if (data is Map) {
      return data[TokenJsonKeys.accessTokenResponse] as String? ??
          data[TokenJsonKeys.accessTokenResponseCamel] as String?;
    }
    return null;
  }

  String? parseRefreshToken(dynamic data) {
    if (refreshTokenFromRefresh != null) {
      return refreshTokenFromRefresh!(data);
    }
    if (data is Map) {
      return data[TokenJsonKeys.refreshTokenResponse] as String? ??
          data[TokenJsonKeys.refreshTokenResponseCamel] as String?;
    }
    return null;
  }
}

/// Must be overridden in the host app:
///
/// ```dart
/// ProviderScope(
///   overrides: [
///     appCoreConfigProvider.overrideWithValue(
///       AppCoreConfig(baseUrl: 'https://api.example.com'),
///     ),
///   ],
/// )
/// ```
final appCoreConfigProvider = Provider<AppCoreConfig>((ref) {
  throw UnimplementedError(
    'Override appCoreConfigProvider in ProviderScope with AppCoreConfig(baseUrl: ...).',
  );
});
