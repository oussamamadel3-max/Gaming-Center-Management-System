/// DTOs matching `Backend/Application/Dtos/Auth/*` (camelCase JSON).
class LoginRequestDto {
  const LoginRequestDto({
    required this.userName,
    required this.password,
  });

  final String userName;
  final String password;

  Map<String, dynamic> toJson() => {
    'userName': userName,
    'password': password,
  };
}

/// Authenticated user profile returned by `POST /api/Auth/login` and `GET /api/Auth/me`.
class AuthUserDto {
  const AuthUserDto({
    required this.id,
    required this.userName,
    required this.fullName,
    this.centerId,
    required this.isServiceProvider,
    this.permissions = const [],
  });

  final String id;
  final String userName;
  final String fullName;
  final String? centerId;
  final bool isServiceProvider;
  final List<String> permissions;

  factory AuthUserDto.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'];
    return AuthUserDto(
      id: (json['id'] as String?) ?? '',
      userName: (json['userName'] as String?) ?? '',
      fullName: (json['fullName'] as String?) ?? '',
      centerId: json['centerId'] as String?,
      isServiceProvider: (json['isServiceProvider'] as bool?) ?? false,
      permissions: rawPerms is List
          ? rawPerms.whereType<String>().toList()
          : const [],
    );
  }
}

/// Response payload from `POST /api/Auth/login` (`ApiResponse.data`).
class LoginResponseDto {
  const LoginResponseDto({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAtUtc,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessTokenExpiresAtUtc;
  final AuthUserDto user;

  factory LoginResponseDto.fromJson(Map<String, dynamic> json) {
    final rawExpiry = json['accessTokenExpiresAtUtc'] as String?;
    return LoginResponseDto(
      accessToken: (json['accessToken'] as String?) ?? '',
      refreshToken: (json['refreshToken'] as String?) ?? '',
      accessTokenExpiresAtUtc: rawExpiry != null
          ? DateTime.parse(rawExpiry).toUtc()
          : DateTime.now().toUtc(),
      user: AuthUserDto.fromJson(
        (json['user'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
    );
  }
}
