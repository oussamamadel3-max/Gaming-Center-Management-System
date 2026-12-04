import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../auth/application/auth_providers.dart';
import '../application/dashboard_providers.dart';
import 'dashboard_controller.dart';

/// Dashboard home (`FR-026`, SRS §10.1.2 "لوحة التحكم").
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const DashboardScreen();

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with RouteAware {
  static final _usd = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
    decimalDigits: 2,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) appRouteObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  /// Called when a route pushed on top of the Dashboard (e.g. Devices,
  /// Sales) is popped and the Dashboard is visible again — reloads so a
  /// financial operation completed on that other screen (session end, sale,
  /// purchase, expense) is reflected without a manual refresh (`DEF-19`).
  @override
  void didPopNext() {
    ref.read(dashboardControllerProvider.notifier).load(refresh: true);
  }

  String _money(double v) => _usd.format(v);

  String _periodLabel(DashboardPeriod p) => switch (p) {
    DashboardPeriod.today => 'اليوم',
    DashboardPeriod.week => 'الأسبوع',
    DashboardPeriod.month => 'الشهر',
    DashboardPeriod.custom => 'مخصص',
  };

  Future<void> _pickCustom(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: DateTimeRange(
        start: now.subtract(const Duration(days: 7)),
        end: now,
      ),
      helpText: 'اختر الفترة',
    );
    if (range == null) return;
    final from = DateTime.utc(
      range.start.year,
      range.start.month,
      range.start.day,
    );
    final to = DateTime.utc(
      range.end.year,
      range.end.month,
      range.end.day,
      23,
      59,
      59,
    );
    await ref
        .read(dashboardControllerProvider.notifier)
        .setCustomRange(from, to);
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authUseCasesProvider).logout();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardControllerProvider);
    final controller = ref.read(dashboardControllerProvider.notifier);
    final theme = Theme.of(context);
    final data = state.data;

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة التحكم'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: state.isLoading
                ? null
                : () => controller.load(refresh: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => _logout(context, ref),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              break;
            case 1:
              context.push(GamingRoutes.devices);
            case 2:
              context.push(GamingRoutes.salesHistory);
            case 3:
              context.push(GamingRoutes.ledger);
            case 4:
              context.push(GamingRoutes.reports);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.devices_other_outlined),
            selectedIcon: Icon(Icons.devices_other_rounded),
            label: 'الأجهزة',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale_rounded),
            label: 'المبيعات',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_vert_outlined),
            selectedIcon: Icon(Icons.swap_vert_rounded),
            label: 'الوارد',
          ),
          NavigationDestination(
            icon: Icon(Icons.assessment_outlined),
            selectedIcon: Icon(Icons.assessment_rounded),
            label: 'التقارير',
          ),
        ],
      ),
      body: state.isLoading && data == null
          ? const Center(child: CircularProgressIndicator())
          : state.errorMessage != null && data == null
          ? MyEmptyState.error(
              subtitle: state.errorMessage!,
              onRetry: () => controller.load(),
              size: MyEmptySize.lg,
            )
          : RefreshIndicator(
              onRefresh: () => controller.load(refresh: true),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  Text(
                    'الفترة',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in DashboardPeriod.values)
                        ChoiceChip(
                          label: Text(_periodLabel(p)),
                          selected: state.period == p,
                          onSelected: (_) {
                            if (p == DashboardPeriod.custom) {
                              _pickCustom(context, ref);
                            } else {
                              controller.setPeriod(p);
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'المؤشرات المالية',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.45,
                    children: [
                      _MetricCard(
                        title: 'إجمالي الإيرادات',
                        value: _money(data?.totalRevenue ?? 0),
                        icon: Icons.trending_up_rounded,
                        color: Colors.teal,
                      ),
                      _MetricCard(
                        title: 'إيراد اللعب',
                        value: _money(data?.playRevenue ?? 0),
                        icon: Icons.sports_esports_rounded,
                        color: Colors.indigo,
                      ),
                      _MetricCard(
                        title: 'إيراد المبيعات',
                        value: _money(data?.salesRevenue ?? 0),
                        icon: Icons.point_of_sale_rounded,
                        color: Colors.deepPurple,
                      ),
                      _MetricCard(
                        title: 'إجمالي المصروفات',
                        value: _money(data?.totalExpenses ?? 0),
                        icon: Icons.money_off_rounded,
                        color: Colors.brown,
                      ),
                      _MetricCard(
                        title: 'صافي الربح',
                        value: _money(data?.netProfit ?? 0),
                        icon: Icons.account_balance_wallet_rounded,
                        color: (data?.netProfit ?? 0) >= 0
                            ? Colors.green
                            : Colors.red,
                        emphasize: true,
                      ),
                      _MetricCard(
                        title: 'جلسات / مبيعات',
                        value:
                            '${data?.completedSessionsCount ?? 0} / ${data?.salesCount ?? 0}',
                        icon: Icons.receipt_long_rounded,
                        color: Colors.blueGrey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'حالة الأجهزة (لحظية)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _DeviceCountCard(
                          label: 'متاح',
                          count: data?.availableDevices ?? 0,
                          color: Colors.green.shade700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DeviceCountCard(
                          label: 'مشغول',
                          count: data?.busyDevices ?? 0,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _DeviceCountCard(
                          label: 'صيانة',
                          count: data?.maintenanceDevices ?? 0,
                          color: Colors.blueGrey,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DeviceCountCard(
                          label: 'معطّل',
                          count: data?.disabledDevices ?? 0,
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'جلسات نشطة الآن: ${data?.activeSessions ?? 0}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'تنقل سريع',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _QuickNavChip(
                        icon: Icons.devices_other_rounded,
                        label: 'الأجهزة',
                        onTap: () => context.push(GamingRoutes.devices),
                      ),
                      _QuickNavChip(
                        icon: Icons.point_of_sale_rounded,
                        label: 'المبيعات',
                        onTap: () => context.push(GamingRoutes.salesHistory),
                      ),
                      _QuickNavChip(
                        icon: Icons.assessment_outlined,
                        label: 'التقارير',
                        onTap: () => context.push(GamingRoutes.reports),
                      ),
                      _QuickNavChip(
                        icon: Icons.swap_vert_rounded,
                        label: 'الوارد والصادر',
                        onTap: () => context.push(GamingRoutes.ledger),
                      ),
                      _QuickNavChip(
                        icon: Icons.shopping_bag_outlined,
                        label: 'المشتريات',
                        onTap: () => context.push(GamingRoutes.purchases),
                      ),
                      _QuickNavChip(
                        icon: Icons.receipt_outlined,
                        label: 'المصاريف',
                        onTap: () => context.push(GamingRoutes.expenses),
                      ),
                    ],
                  ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.emphasize = false,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const Spacer(),
          Text(
            title,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: emphasize ? color : theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCountCard extends StatelessWidget {
  const _DeviceCountCard({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _QuickNavChip extends StatelessWidget {
  const _QuickNavChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
