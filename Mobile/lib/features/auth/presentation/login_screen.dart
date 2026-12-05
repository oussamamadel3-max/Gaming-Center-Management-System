import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/translations/app_localization.dart';
import '../../../core/widgets/my_inline_error.dart';
import '../../../shared/design/gaming_design.dart';
import 'login_controller.dart';

/// Login screen (`FR-001`, SRS §10.1.2 "تسجيل الدخول").
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const LoginScreen();

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final l10n = context.tr;
    await ref.read(loginControllerProvider.notifier).submit(
      userName: _usernameController.text,
      password: _passwordController.text,
      requiredFieldMessage: l10n.loginErrorRequired,
      invalidCredentialsMessage: l10n.loginErrorGeneric,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.tr;
    final state = ref.watch(loginControllerProvider);
    final controller = ref.read(loginControllerProvider.notifier);

    return Scaffold(
      backgroundColor: GcColors.bg,
      body: GcBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 82,
                        height: 82,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: GcColors.brand,
                          borderRadius: BorderRadius.circular(26),
                        ),
                        child: const Text('🎮', style: TextStyle(fontSize: 40)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.loginWelcomeBack,
                      textAlign: TextAlign.center,
                      style: gcText(size: 23, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.loginWelcomeSubtitle,
                      textAlign: TextAlign.center,
                      style: gcText(size: 12.5, color: GcColors.muted),
                    ),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _usernameController,
                      enabled: !state.isSubmitting,
                      style: gcText(),
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      onChanged: (_) => controller.clearUsernameError(),
                      onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                      decoration: InputDecoration(
                        labelText: l10n.loginUsername,
                        errorText: state.usernameError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      focusNode: _passwordFocus,
                      enabled: !state.isSubmitting,
                      obscureText: state.obscurePassword,
                      style: gcText(),
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onChanged: (_) => controller.clearPasswordError(),
                      onFieldSubmitted: (_) => _onSubmit(),
                      decoration: InputDecoration(
                        labelText: l10n.loginPassword,
                        errorText: state.passwordError,
                        suffixIcon: IconButton(
                          onPressed: state.isSubmitting
                              ? null
                              : controller.togglePasswordVisibility,
                          icon: Icon(
                            state.obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: GcColors.muted,
                          ),
                        ),
                      ),
                    ),
                    if (state.formError != null) ...[
                      const SizedBox(height: 8),
                      MyInlineError(message: state.formError!),
                    ],
                    const SizedBox(height: 18),
                    GcPrimaryButton(
                      label: l10n.loginSubmit,
                      busy: state.isSubmitting,
                      onPressed: _onSubmit,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'يُنشأ حساب العميل من مالك النظام. لا يوجد تسجيل ذاتي.',
                      textAlign: TextAlign.center,
                      style: gcText(size: 11, color: GcColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
