import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures/failure.dart';
import '../../../core/errors/result/result.dart';
import '../application/auth_providers.dart';

class LoginUiState {
  const LoginUiState({
    this.isSubmitting = false,
    this.obscurePassword = true,
    this.usernameError,
    this.passwordError,
    this.formError,
  });

  final bool isSubmitting;
  final bool obscurePassword;
  final String? usernameError;
  final String? passwordError;
  final String? formError;

  LoginUiState copyWith({
    bool? isSubmitting,
    bool? obscurePassword,
    String? usernameError,
    bool clearUsernameError = false,
    String? passwordError,
    bool clearPasswordError = false,
    String? formError,
    bool clearFormError = false,
  }) {
    return LoginUiState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      obscurePassword: obscurePassword ?? this.obscurePassword,
      usernameError:
          clearUsernameError ? null : (usernameError ?? this.usernameError),
      passwordError:
          clearPasswordError ? null : (passwordError ?? this.passwordError),
      formError: clearFormError ? null : (formError ?? this.formError),
    );
  }
}

class LoginController extends Notifier<LoginUiState> {
  @override
  LoginUiState build() => const LoginUiState();

  void togglePasswordVisibility() {
    state = state.copyWith(obscurePassword: !state.obscurePassword);
  }

  void clearUsernameError() {
    if (state.usernameError != null || state.formError != null) {
      state = state.copyWith(clearUsernameError: true, clearFormError: true);
    }
  }

  void clearPasswordError() {
    if (state.passwordError != null || state.formError != null) {
      state = state.copyWith(clearPasswordError: true, clearFormError: true);
    }
  }

  Future<bool> submit({
    required String userName,
    required String password,
    required String requiredFieldMessage,
    required String invalidCredentialsMessage,
  }) async {
    final trimmedUser = userName.trim();
    final userErr = trimmedUser.isEmpty ? requiredFieldMessage : null;
    final passErr = password.isEmpty ? requiredFieldMessage : null;

    if (userErr != null || passErr != null) {
      state = state.copyWith(
        usernameError: userErr,
        passwordError: passErr,
        clearFormError: true,
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearUsernameError: true,
      clearPasswordError: true,
      clearFormError: true,
    );

    final result = await ref
        .read(authUseCasesProvider)
        .login(userName: trimmedUser, password: password);

    switch (result) {
      case Success():
        state = state.copyWith(isSubmitting: false);
        return true;
      case Failure_(:final failure):
        _applyFailure(failure, invalidCredentialsMessage);
        return false;
    }
  }

  void _applyFailure(Failure failure, String invalidCredentialsMessage) {
    switch (failure) {
      case ValidationFailure(:final message, :final errors):
        final userErr = _firstError(errors, ['userName', 'UserName']);
        final passErr = _firstError(errors, ['password', 'Password']);
        state = state.copyWith(
          isSubmitting: false,
          usernameError: userErr,
          passwordError: passErr,
          formError: (userErr == null && passErr == null) ? message : null,
        );
      case UnauthorizedFailure(:final message):
        state = state.copyWith(
          isSubmitting: false,
          formError: message.isNotEmpty ? message : invalidCredentialsMessage,
        );
      default:
        state = state.copyWith(
          isSubmitting: false,
          formError: failure.message,
        );
    }
  }

  String? _firstError(Map<String, List<String>> errors, List<String> keys) {
    for (final k in keys) {
      final list = errors[k];
      if (list != null && list.isNotEmpty) return list.first;
    }
    return null;
  }
}

final loginControllerProvider =
    NotifierProvider<LoginController, LoginUiState>(LoginController.new);
