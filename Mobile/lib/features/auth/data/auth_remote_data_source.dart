import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import 'auth_models.dart';

/// Remote data source for `/api/Auth/*` endpoints using `app_core`'s [ApiClient].
class AuthRemoteDataSource extends ApiClient {
  AuthRemoteDataSource(super.dio);

  Future<Result<LoginResponseDto>> login(LoginRequestDto request) {
    return post<LoginResponseDto>(
      GamingCenterEndpoints.authLogin,
      data: request.toJson(),
      parser: (json) => LoginResponseDto.fromJson(
        (json as Map).cast<String, dynamic>(),
      ),
    );
  }

  Future<Result<void>> logout() {
    return post<void>(
      GamingCenterEndpoints.authLogout,
      parser: (_) {},
    );
  }

  Future<Result<AuthUserDto>> me() {
    return get<AuthUserDto>(
      GamingCenterEndpoints.authMe,
      parser: (json) => AuthUserDto.fromJson(
        (json as Map).cast<String, dynamic>(),
      ),
    );
  }

  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) {
    return post<void>(
      GamingCenterEndpoints.authChangePassword,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
      parser: (_) {},
    );
  }
}
