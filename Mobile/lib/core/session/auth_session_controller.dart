import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_core_config.dart';
import '../storage/session_storage.dart';
import '../storage/secure_storage_service.dart';
import 'auth_session_state.dart';

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final sessionStorageProvider = Provider<SessionStorage>((ref) {
  return SessionStorage(ref.watch(secureStorageServiceProvider));
});

class AuthSessionController extends Notifier<AuthSessionState> {
  @override
  AuthSessionState build() {
    ref.keepAlive();
    _restore();
    return const AuthSessionState();
  }

  SessionStorage get _sessionStorage => ref.read(sessionStorageProvider);

  AppCoreConfig get _config => ref.read(appCoreConfigProvider);

  Future<void> _restore() async {
    try {
      final hasSession = await _sessionStorage.hasSession();
      if (!hasSession) {
        state = const AuthSessionState(
          status: AuthSessionStatus.unauthenticated,
        );
        return;
      }
      final profile = await _sessionStorage.getUserProfileJson();
      final keys = _config.profileKeys;
      final roleCode = profile?[keys.roleCode] as String?;
      final userId = profile?[keys.userId] as String?;
      final displayName = profile?[keys.displayName] as String?;

      state = AuthSessionState(
        status: AuthSessionStatus.authenticated,
        roleCode: roleCode,
        userId: userId,
        displayName: displayName,
      );
    } catch (_) {
      await _sessionStorage.clear();
      state = const AuthSessionState(status: AuthSessionStatus.unauthenticated);
    }
  }

  void setAuthenticated({
    String? roleCode,
    required String userId,
    String? displayName,
  }) {
    state = AuthSessionState(
      status: AuthSessionStatus.authenticated,
      roleCode: roleCode,
      userId: userId,
      displayName: displayName,
    );
  }

  Future<void> setSessionExpired() async {
    await _sessionStorage.clear();
    state = const AuthSessionState(status: AuthSessionStatus.sessionExpired);
  }

  Future<void> logout() async {
    await _sessionStorage.clear();
    state = const AuthSessionState(status: AuthSessionStatus.unauthenticated);
  }
}

final authSessionProvider =
    NotifierProvider<AuthSessionController, AuthSessionState>(
      AuthSessionController.new,
    );
