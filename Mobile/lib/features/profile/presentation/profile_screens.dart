import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/session/auth_session_controller.dart';
import '../../../shared/design/gaming_design.dart';
import '../../accounts/presentation/account_screens.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/auth_models.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const ProfileScreen();

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  AuthUserDto? _user;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await ref.read(authRepositoryProvider).getCurrentUser();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result is Success<AuthUserDto>) {
        _user = result.data;
        _error = null;
        ref.read(authSessionProvider.notifier).setSubscriptionActive(result.data.subscriptionActive);
      } else {
        _error = (result as Failure_<AuthUserDto>).failure.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    return Scaffold(
      backgroundColor: GcColors.bg,
      body: GcBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('الملف الشخصي', style: gcText(size: 23, weight: FontWeight.w700)),
                    if (_error != null) Text(_error!, style: gcText(color: GcColors.pink)),
                    if (user != null) ...[
                      const SizedBox(height: 12),
                      _row('اسم المستخدم', user.userName),
                      _row('تاريخ إنشاء الحساب', formatUtcDate(user.createdAtUtc)),
                      _row('بداية الاشتراك', formatUtcDate(user.subscriptionStartUtc)),
                      _row('نهاية الاشتراك', formatUtcDate(user.subscriptionEndUtc)),
                      const SizedBox(height: 16),
                      GcPrimaryButton(
                        label: 'تغيير كلمة المرور',
                        onPressed: () => context.push(GamingRoutes.changePassword),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => context.pop(),
                      child: Text('رجوع', style: gcText()),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: gcText(color: GcColors.muted))),
          Text(value, style: gcText(weight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const ChangePasswordScreen();

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(authRemoteDataSourceProvider).changePassword(
      currentPassword: _current.text,
      newPassword: _next.text,
      confirmPassword: _confirm.text,
    );
    if (!mounted) return;
    if (result is Success<void>) {
      // Server revoked every refresh session; clear local auth and require a new login.
      await ref.read(authUseCasesProvider).logout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تغيير كلمة المرور. سجّل الدخول من جديد.')),
      );
      context.go(AppRoutes.login);
      return;
    }
    setState(() {
      _busy = false;
      _error = (result as Failure_<void>).failure.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GcColors.bg,
      body: GcBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('تغيير كلمة المرور', style: gcText(size: 23, weight: FontWeight.w700)),
              const SizedBox(height: 16),
              TextField(controller: _current, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور الحالية'), style: gcText()),
              const SizedBox(height: 12),
              TextField(controller: _next, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة'), style: gcText()),
              const SizedBox(height: 12),
              TextField(controller: _confirm, obscureText: true, decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور'), style: gcText()),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: gcText(color: GcColors.pink)),
              ],
              const SizedBox(height: 18),
              GcPrimaryButton(label: 'حفظ', busy: _busy, onPressed: _busy ? null : _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class SubscriptionExpiredScreen extends ConsumerStatefulWidget {
  const SubscriptionExpiredScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const SubscriptionExpiredScreen();

  @override
  ConsumerState<SubscriptionExpiredScreen> createState() => _SubscriptionExpiredScreenState();
}

class _SubscriptionExpiredScreenState extends ConsumerState<SubscriptionExpiredScreen> {
  String? _note;

  Future<void> _refresh() async {
    final result = await ref.read(authRepositoryProvider).getCurrentUser();
    if (!mounted) return;
    if (result is Success<AuthUserDto>) {
      await ref.read(authSessionProvider.notifier).setSubscriptionActive(result.data.subscriptionActive);
      if (!mounted) return;
      if (result.data.subscriptionActive) {
        context.go(AppRoutes.home);
      } else {
        setState(() => _note = 'الاشتراك ما زال غير فعّال.');
      }
    } else {
      setState(() => _note = (result as Failure_<AuthUserDto>).failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GcColors.bg,
      body: GcBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Text('الاشتراك غير فعّال', textAlign: TextAlign.center, style: gcText(size: 24, weight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  'يمكنك عرض الملف وتغيير كلمة المرور. تشغيل المركز يعود بعد تجديد الاشتراك.',
                  textAlign: TextAlign.center,
                  style: gcText(color: GcColors.muted),
                ),
                if (_note != null) ...[
                  const SizedBox(height: 12),
                  Text(_note!, textAlign: TextAlign.center, style: gcText(color: GcColors.orange)),
                ],
                const Spacer(),
                GcPrimaryButton(
                  label: 'الملف الشخصي',
                  onPressed: () => context.push(GamingRoutes.profile),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => context.push(GamingRoutes.changePassword),
                  child: Text('تغيير كلمة المرور', style: gcText()),
                ),
                TextButton(
                  onPressed: _refresh,
                  child: Text('تحديث حالة الاشتراك', style: gcText(color: GcColors.blue)),
                ),
                TextButton(
                  onPressed: () => ref.read(authUseCasesProvider).logout(),
                  child: Text('خروج', style: gcText(color: GcColors.pink)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
