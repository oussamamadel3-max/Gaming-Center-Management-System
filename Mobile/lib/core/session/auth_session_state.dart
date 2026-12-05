enum AuthSessionStatus {
  unknown,
  authenticated,
  unauthenticated,
  sessionExpired,
}

class AuthSessionState {
  const AuthSessionState({
    this.status = AuthSessionStatus.unknown,
    this.roleCode,
    this.userId,
    this.displayName,
    this.subscriptionActive = true,
  });

  final AuthSessionStatus status;
  final String? roleCode;
  final String? userId;
  final String? displayName;

  /// False when the customer subscription window is missing or closed.
  final bool subscriptionActive;

  bool get isAuthenticated => status == AuthSessionStatus.authenticated;

  AuthSessionState copyWith({
    AuthSessionStatus? status,
    String? roleCode,
    String? userId,
    String? displayName,
    bool? subscriptionActive,
  }) {
    return AuthSessionState(
      status: status ?? this.status,
      roleCode: roleCode ?? this.roleCode,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      subscriptionActive: subscriptionActive ?? this.subscriptionActive,
    );
  }
}
