import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/session/auth_session_controller.dart';
import '../data/auth_models.dart';
import '../data/auth_remote_data_source.dart';
import '../data/auth_repository.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remote: ref.watch(authRemoteDataSourceProvider),
    sessionStorage: ref.watch(sessionStorageProvider),
  );
});

/// Orchestrates login + updates [authSessionProvider] so `GoRouter` navigates to home.
class AuthUseCases {
  AuthUseCases(this._ref);

  final Ref _ref;

  Future<Result<AuthUserDto>> login({
    required String userName,
    required String password,
  }) async {
    final result = await _ref
        .read(authRepositoryProvider)
        .login(userName: userName, password: password);

    if (result is Success<AuthUserDto>) {
      final user = result.data;
      _ref.read(authSessionProvider.notifier).setAuthenticated(
        userId: user.id,
        displayName: user.fullName.isNotEmpty ? user.fullName : user.userName,
        roleCode: user.isServiceProvider ? 'ServiceProvider' : 'CenterOwner',
        subscriptionActive: user.subscriptionActive,
      );
    }

    return result;
  }

  Future<void> logout() async {
    await _ref.read(authRepositoryProvider).logout();
    await _ref.read(authSessionProvider.notifier).logout();
  }
}

final authUseCasesProvider = Provider<AuthUseCases>((ref) => AuthUseCases(ref));
