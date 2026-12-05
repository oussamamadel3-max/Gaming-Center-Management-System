import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/paged_list.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/sync/data_revision.dart';
import '../../../shared/design/gaming_design.dart';
import '../../auth/application/auth_providers.dart';
import '../data/accounts_api.dart';

final accountsApiProvider = Provider<AccountsRemoteDataSource>((ref) {
  return AccountsRemoteDataSource(ref.watch(dioProvider));
});

String formatUtcDate(DateTime? value) {
  if (value == null) return 'غير محدد';
  final u = value.toUtc();
  final m = u.month.toString().padLeft(2, '0');
  final d = u.day.toString().padLeft(2, '0');
  return '${u.year}-$m-$d';
}

class OwnerBar extends ConsumerWidget {
  const OwnerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => context.go(GamingRoutes.accounts),
              child: Text('الحسابات', style: gcText(weight: FontWeight.w700)),
            ),
          ),
          Expanded(
            child: TextButton(
              onPressed: () => ref.read(authUseCasesProvider).logout(),
              child: Text('خروج', style: gcText(color: GcColors.pink, weight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class AccountsListScreen extends ConsumerStatefulWidget {
  const AccountsListScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const AccountsListScreen();

  @override
  ConsumerState<AccountsListScreen> createState() => _AccountsListScreenState();
}

class _AccountsListScreenState extends ConsumerState<AccountsListScreen> {
  List<AccountListItem> _items = const [];
  String? _error;
  bool _loading = true;
  bool _loadingMore = false;
  int _page = 1;
  bool _hasNextPage = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
      _hasNextPage = false;
    });
    final result = await ref.read(accountsApiProvider).list(page: 1);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result is Success<PagedList<AccountListItem>>) {
        _items = result.data.items;
        _page = result.data.page;
        _hasNextPage = result.data.hasNextPage;
      } else {
        _error = (result as Failure_<PagedList<AccountListItem>>).failure.message;
      }
    });
  }

  Future<void> _loadMore() async {
    if (!_hasNextPage || _loadingMore || _loading) return;
    setState(() => _loadingMore = true);
    final result = await ref.read(accountsApiProvider).list(page: _page + 1);
    if (!mounted) return;
    setState(() {
      _loadingMore = false;
      if (result is Success<PagedList<AccountListItem>>) {
        _items = [..._items, ...result.data.items];
        _page = result.data.page;
        _hasNextPage = result.data.hasNextPage;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    listenForDataRevision(ref, _load);
    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const OwnerBar(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await context.push<bool>(GamingRoutes.accountCreate);
          if (created == true) _load();
        },
        backgroundColor: GcColors.blue,
        label: Text('حساب جديد', style: gcText(weight: FontWeight.w700)),
      ),
      body: GcBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!, style: gcText()))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.axis == Axis.vertical &&
                        notification.metrics.maxScrollExtent - notification.metrics.pixels <= 240) {
                      _loadMore();
                    }
                    return false;
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    children: [
                      Text('حسابات العملاء', style: gcText(size: 23, weight: FontWeight.w700)),
                      Text('اسم المستخدم، البريد، ونهاية الاشتراك', style: gcText(size: 12.5, color: GcColors.muted)),
                      const SizedBox(height: 14),
                      if (_items.isEmpty)
                        Text('لا توجد حسابات بعد.', style: gcText(color: GcColors.muted)),
                      for (final item in _items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: GcColors.panel,
                            borderRadius: BorderRadius.circular(16),
                            child: ListTile(
                              onTap: () async {
                                await context.push(GamingRoutes.accountDetail(item.userId));
                                if (mounted) _load();
                              },
                              title: Text(item.userName, style: gcText(weight: FontWeight.w700)),
                              subtitle: Text(
                                '${item.email}\nينتهي: ${formatUtcDate(item.subscriptionEndUtc)}',
                                style: gcText(size: 12, color: GcColors.muted),
                              ),
                              isThreeLine: true,
                            ),
                          ),
                        ),
                    ],
                  ),
                  ),
                ),
        ),
      ),
    );
  }
}

class AccountCreateScreen extends ConsumerStatefulWidget {
  const AccountCreateScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const AccountCreateScreen();

  @override
  ConsumerState<AccountCreateScreen> createState() => _AccountCreateScreenState();
}

class _AccountCreateScreenState extends ConsumerState<AccountCreateScreen> {
  final _user = TextEditingController();
  final _password = TextEditingController();
  final _email = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(accountsApiProvider).create(
      userName: _user.text.trim(),
      password: _password.text,
      email: _email.text.trim(),
    );
    if (!mounted) return;
    if (result is Success<AccountDetail>) {
      ref.read(dataRevisionProvider.notifier).bump();
      context.pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = (result as Failure_<AccountDetail>).failure.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const OwnerBar(),
      body: GcBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('حساب عميل جديد', style: gcText(size: 23, weight: FontWeight.w700)),
              Text('يُضبط الاشتراك لاحقاً من شاشة التجديد.', style: gcText(size: 12.5, color: GcColors.muted)),
              const SizedBox(height: 16),
              TextField(controller: _user, decoration: const InputDecoration(labelText: 'اسم المستخدم'), style: gcText()),
              const SizedBox(height: 12),
              TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور'), style: gcText()),
              const SizedBox(height: 12),
              TextField(controller: _email, decoration: const InputDecoration(labelText: 'البريد الإلكتروني'), style: gcText()),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: gcText(color: GcColors.pink)),
              ],
              const SizedBox(height: 18),
              GcPrimaryButton(label: 'إنشاء الحساب', busy: _busy, onPressed: _busy ? null : _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountDetailScreen extends ConsumerStatefulWidget {
  const AccountDetailScreen({super.key, required this.userId});

  final String userId;

  static Widget builder(BuildContext context, GoRouterState state) =>
      AccountDetailScreen(userId: state.pathParameters['userId'] ?? '');

  @override
  ConsumerState<AccountDetailScreen> createState() => _AccountDetailScreenState();
}

class _AccountDetailScreenState extends ConsumerState<AccountDetailScreen> {
  AccountDetail? _detail;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await ref.read(accountsApiProvider).getById(widget.userId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result is Success<AccountDetail>) {
        _detail = result.data;
        _error = null;
      } else {
        _error = (result as Failure_<AccountDetail>).failure.message;
      }
    });
  }

  Future<void> _confirm(bool enable) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: GcColors.panel,
        title: Text(enable ? 'تفعيل الحساب' : 'تعطيل الحساب', style: gcText(weight: FontWeight.w700)),
        content: Text(
          enable
              ? 'سيتمكن العميل من تسجيل الدخول. تاريخ الاشتراك لا يتغير.'
              : 'سيُمنع الدخول وتُلغى جلسات التجديد.',
          style: gcText(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('إلغاء', style: gcText())),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('تأكيد', style: gcText(color: GcColors.blue))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final result = await ref.read(accountsApiProvider).setActive(
      widget.userId,
      active: enable,
      ifMatch: _detail?.ifMatch ?? 'null',
    );
    if (!mounted) return;
    if (result is Success<AccountDetail>) {
      ref.read(dataRevisionProvider.notifier).bump();
      setState(() => _detail = result.data);
    } else {
      setState(() => _error = (result as Failure_<AccountDetail>).failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const OwnerBar(),
      body: GcBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(detail?.userName ?? 'الحساب', style: gcText(size: 23, weight: FontWeight.w700)),
                    if (_error != null) Text(_error!, style: gcText(color: GcColors.pink)),
                    if (detail != null) ...[
                      const SizedBox(height: 12),
                      _row('البريد', detail.email),
                      _row('تاريخ الإنشاء', formatUtcDate(detail.createdAtUtc)),
                      _row('بداية الاشتراك', formatUtcDate(detail.subscriptionStartUtc)),
                      _row('نهاية الاشتراك', formatUtcDate(detail.subscriptionEndUtc)),
                      _row('الحالة', detail.isActive ? 'نشط' : 'معطّل'),
                      const SizedBox(height: 16),
                      GcPrimaryButton(
                        label: 'تجديد الاشتراك',
                        onPressed: () async {
                          final changed = await context.push<bool>(GamingRoutes.subscriptionRenew(widget.userId));
                          if (changed == true) _load();
                        },
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => _confirm(!detail.isActive),
                        child: Text(detail.isActive ? 'تعطيل الحساب' : 'تفعيل الحساب', style: gcText()),
                      ),
                    ],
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

class SubscriptionRenewScreen extends ConsumerStatefulWidget {
  const SubscriptionRenewScreen({super.key, required this.userId});

  final String userId;

  static Widget builder(BuildContext context, GoRouterState state) =>
      SubscriptionRenewScreen(userId: state.pathParameters['userId'] ?? '');

  @override
  ConsumerState<SubscriptionRenewScreen> createState() => _SubscriptionRenewScreenState();
}

class _SubscriptionRenewScreenState extends ConsumerState<SubscriptionRenewScreen> {
  DateTime? _start;
  DateTime? _end;
  String _ifMatch = 'null';
  String? _error;
  bool _busy = false;

  Future<DateTime?> _pick(DateTime? current) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      initialDate: current ?? now,
      helpText: 'تاريخ UTC',
    );
  }

  Future<void> _save() async {
    final start = _start;
    final end = _end;
    if (start == null || end == null) {
      setState(() => _error = 'اختر البداية والنهاية.');
      return;
    }
    final startUtc = DateTime.utc(start.year, start.month, start.day);
    final endUtc = DateTime.utc(end.year, end.month, end.day);
    if (!endUtc.isAfter(startUtc)) {
      setState(() => _error = 'تاريخ النهاية يجب أن يكون بعد البداية.');
      return;
    }
    final current = await ref.read(accountsApiProvider).getById(widget.userId);
    if (!mounted) return;
    if (current is Success<AccountDetail>) {
      _ifMatch = current.data.ifMatch;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(accountsApiProvider).setSubscription(
      userId: widget.userId,
      startUtc: startUtc,
      endUtc: endUtc,
      ifMatch: _ifMatch,
    );
    if (!mounted) return;
    if (result is Success<AccountDetail>) {
      ref.read(dataRevisionProvider.notifier).bump();
      context.pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = (result as Failure_<AccountDetail>).failure.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const OwnerBar(),
      body: GcBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('تجديد الاشتراك', style: gcText(size: 23, weight: FontWeight.w700)),
              Text('النهاية غير شاملة: الاشتراك يغلق في بداية هذا اليوم.', style: gcText(size: 12.5, color: GcColors.muted)),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () async {
                  final picked = await _pick(_start);
                  if (picked != null) setState(() => _start = picked);
                },
                child: Text('البداية: ${formatUtcDate(_start == null ? null : DateTime.utc(_start!.year, _start!.month, _start!.day))}', style: gcText()),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () async {
                  final picked = await _pick(_end);
                  if (picked != null) setState(() => _end = picked);
                },
                child: Text('النهاية: ${formatUtcDate(_end == null ? null : DateTime.utc(_end!.year, _end!.month, _end!.day))}', style: gcText()),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: gcText(color: GcColors.pink)),
              ],
              const SizedBox(height: 18),
              GcPrimaryButton(label: 'حفظ الاشتراك', busy: _busy, onPressed: _busy ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
