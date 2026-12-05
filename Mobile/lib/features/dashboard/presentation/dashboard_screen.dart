import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/design/gaming_design.dart';
import '../../auth/application/auth_providers.dart';
import '../application/dashboard_providers.dart';
import '../../../core/sync/data_revision.dart';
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
    listenForDataRevision(
      ref,
      () => ref.read(dashboardControllerProvider.notifier).load(refresh: true),
    );
    final data = state.data;

    final periods = DashboardPeriod.values;
    final avail = data?.availableDevices ?? 0;
    final busy = data?.busyDevices ?? 0;
    final deviceTotal = avail + busy;
    final busyRatio = deviceTotal == 0 ? 0.0 : busy / deviceTotal;

    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const GcFloatingNav(index: 0),
      body: GcBackground(
        child: SafeArea(
          child: state.isLoading && data == null
              ? const Center(child: CircularProgressIndicator())
              : state.errorMessage != null && data == null
              ? MyEmptyState.error(
                  subtitle: state.errorMessage!,
                  onRetry: () => controller.load(),
                  size: MyEmptySize.lg,
                )
              : RefreshIndicator(
                  onRefresh: () => controller.load(refresh: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      GcBrandBar(
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'تحديث',
                              onPressed: state.isLoading
                                  ? null
                                  : () => controller.load(refresh: true),
                              icon: const Icon(Icons.refresh_rounded, color: GcColors.text),
                            ),
                            IconButton(
                              tooltip: 'الملف الشخصي',
                              onPressed: () => context.push(GamingRoutes.profile),
                              icon: const Icon(Icons.person_outline_rounded, color: GcColors.text),
                            ),
                            IconButton(
                              tooltip: 'تسجيل الخروج',
                              onPressed: () => _logout(context, ref),
                              icon: const Icon(Icons.logout_rounded, color: GcColors.text),
                            ),
                          ],
                        ),
                      ),
                      Text('مرحباً، صاحب المركز 👋', style: gcText(size: 23, weight: FontWeight.w700)),
                      Text('إليك ملخص أداء مركزك', style: gcText(size: 12.5, color: GcColors.muted)),
                      const SizedBox(height: 14),
                      GcPeriodSelector(
                        labels: [for (final p in periods) _periodLabel(p)],
                        selectedIndex: periods.indexOf(state.period),
                        onSelected: (i) {
                          final p = periods[i];
                          if (p == DashboardPeriod.custom) {
                            _pickCustom(context, ref);
                          } else {
                            controller.setPeriod(p);
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: const Color(0xFF30406E)),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF131B3E), Color(0xFF0B1026)],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('صافي الربح · USD', style: gcText(size: 12.5, color: const Color(0xFF9FC3FF))),
                            const SizedBox(height: 8),
                            Text(
                              _money(data?.netProfit ?? 0),
                              style: gcText(size: 36, weight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 11,
                        crossAxisSpacing: 11,
                        childAspectRatio: 1.35,
                        children: [
                          GcMetricCard(label: 'إجمالي الإيرادات', value: _money(data?.totalRevenue ?? 0), emoji: '💰', accent: GcColors.blue),
                          GcMetricCard(label: 'إيراد اللعب', value: _money(data?.playRevenue ?? 0), emoji: '🎮', accent: GcColors.green),
                          GcMetricCard(label: 'إيراد المبيعات', value: _money(data?.salesRevenue ?? 0), emoji: '🥤', accent: GcColors.orange),
                          GcMetricCard(label: 'إجمالي المصروفات', value: _money(data?.totalExpenses ?? 0), emoji: '💸', accent: GcColors.purple),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text('حالة الأجهزة الآن', style: gcText(size: 17, weight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _StatusTile(label: 'متاحة', count: avail, color: GcColors.green)),
                          const SizedBox(width: 10),
                          Expanded(child: _StatusTile(label: 'مشغولة', count: busy, color: GcColors.purple)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          minHeight: 8,
                          value: busyRatio,
                          backgroundColor: const Color(0xFF121C3E),
                          color: GcColors.blue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'صيانة ${data?.maintenanceDevices ?? 0} · معطّل ${data?.disabledDevices ?? 0}',
                        style: gcText(size: 12, color: GcColors.muted),
                      ),
                      const SizedBox(height: 18),
                      Text('نشاط الفترة', style: gcText(size: 17, weight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: GcMetricCard(
                              label: 'جلسات اللعب',
                              value: '${data?.completedSessionsCount ?? 0}',
                              emoji: '🎮',
                              accent: GcColors.cyan,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GcMetricCard(
                              label: 'عمليات البيع',
                              value: '${data?.salesCount ?? 0}',
                              emoji: '🛒',
                              accent: GcColors.pink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'جلسات نشطة الآن: ${data?.activeSessions ?? 0}',
                        style: gcText(size: 13, color: GcColors.muted),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: color.withValues(alpha: 0.7)),
        color: color.withValues(alpha: 0.12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: gcText(size: 12, color: const Color(0xFFC7D4EF))),
          Text('$count'.padLeft(2, '0'), style: gcText(size: 28, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}
