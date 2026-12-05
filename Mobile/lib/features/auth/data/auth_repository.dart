import '../../../core/constants/auth_constants.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/storage/session_storage.dart';
import 'auth_models.dart';
import 'auth_remote_data_source.dart';

/// Auth repository contract consumed by `features/auth/application`.
abstract interface class AuthRepository {
  Future<Result<AuthUserDto>> login({
    required String userName,
    required String password,
  });

  Future<Result<void>> logout();

  Future<Result<AuthUserDto>> getCurrentUser();
}

/// Persists JWT + refresh token + minimal profile in [SessionStorage] on login.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required SessionStorage sessionStorage,
  }) : _remote = remote,
       _sessionStorage = sessionStorage;

  final AuthRemoteDataSource _remote;
  final SessionStorage _sessionStorage;

  @override
  Future<Result<AuthUserDto>> login({
    required String userName,
    required String password,
  }) async {
    final result = await _remote.login(
      LoginRequestDto(userName: userName.trim(), password: password),
    );

    if (result is Success<LoginResponseDto>) {
      final data = result.data;
      await _sessionStorage.saveTokens(
        accessToken: data.accessToken,
        refreshToken: data.refreshToken,
      );
      await _sessionStorage.saveUserProfileJson({
        SessionProfileFieldKeys.userId: data.user.id,
        SessionProfileFieldKeys.displayName: data.user.fullName.isNotEmpty
            ? data.user.fullName
            : data.user.userName,
        SessionProfileFieldKeys.roleCode: data.user.isServiceProvider
            ? 'ServiceProvider'
            : 'CenterOwner',
        SessionProfileFieldKeys.subscriptionActive: data.user.subscriptionActive,
      });
      return Success(data.user);
    }

    return Failure_((result as Failure_<LoginResponseDto>).failure);
  }

  @override
  Future<Result<void>> logout() async {
    final result = await _remote.logout();
    await _sessionStorage.clear();
    return result;
  }

  @override
  Future<Result<AuthUserDto>> getCurrentUser() => _remote.me();
}
