import 'package:app_core/shared/gaming_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/design/gaming_design.dart';
import '../application/sale_providers.dart';
import '../../../core/sync/data_revision.dart';
import 'sales_history_controller.dart';

/// Sales history (`FR-016`) with date filter (default last 30 days).
class SalesHistoryScreen extends ConsumerWidget {
  const SalesHistoryScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const SalesHistoryScreen();

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final ui = ref.read(salesHistoryControllerProvider);
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: DateTimeRange(
        start: ui.fromUtc.toLocal(),
        end: ui.toUtc.toLocal(),
      ),
      helpText: 'فترة المبيعات',
    );
    if (range == null) return;
    await ref
        .read(salesHistoryControllerProvider.notifier)
        .setCustomRange(range.start, range.end);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(salesHistoryControllerProvider);
    final controller = ref.read(salesHistoryControllerProvider.notifier);
    listenForDataRevision(
      ref,
      () => ref.read(salesHistoryControllerProvider.notifier).load(refresh: true),
    );
    final fmt = DateFormat('yyyy-MM-dd HH:mm', 'en');
    final dateFmt = DateFormat('yyyy-MM-dd', 'en');

    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const GcFloatingNav(index: 2),
      body: GcBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GcHeaderRow(
                      title: 'المبيعات',
                      subtitle: 'سجل المبيعات المرتبطة والمستقلة',
                      action: GcHeaderButton(
                        label: '＋ بيع جديد',
                        onPressed: () => context.push(GamingRoutes.saleNew),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        GcMiniMetric(
                          label: 'مبيعات اليوم',
                          value: GamingFormatters.money(state.todayTotal),
                          accent: GcColors.green,
                        ),
                        const SizedBox(width: 10),
                        GcMiniMetric(
                          label: 'عدد العمليات',
                          value: '${state.filtered.length}',
                          accent: GcColors.blue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GcSearchField(
                      hintText: '⌕ بحث برقم البيع أو اسم المادة...',
                      onChanged: controller.setSearch,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${dateFmt.format(state.fromUtc.toLocal())}'
                            ' — ${dateFmt.format(state.toUtc.toLocal())}',
                            style: gcText(size: 11.5, color: GcColors.muted),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _pickRange(context, ref),
                          child: const Text('تغيير الفترة'),
                        ),
                        TextButton(
                          onPressed: controller.setLast30Days,
                          child: const Text('30 يوم'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: GcChipsRow(
                        chips: [
                          GcChipData(
                            label: 'الكل',
                            selected: state.linkFilter == SalesLinkFilter.all,
                            onTap: () => controller.setLinkFilter(SalesLinkFilter.all),
                          ),
                          GcChipData(
                            label: 'مرتبطة بجلسة',
                            selected: state.linkFilter == SalesLinkFilter.linked,
                            onTap: () => controller.setLinkFilter(SalesLinkFilter.linked),
                          ),
                          GcChipData(
                            label: 'مستقلة',
                            selected: state.linkFilter == SalesLinkFilter.independent,
                            onTap: () => controller.setLinkFilter(SalesLinkFilter.independent),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.isLoading && state.sales.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : state.errorMessage != null && state.sales.isEmpty
                    ? MyEmptyState.error(
                        subtitle: state.errorMessage!,
                        onRetry: () => controller.load(),
                        size: MyEmptySize.md,
                      )
                    : state.filtered.isEmpty
                    ? MyEmptyState(
                        type: MyEmptyType.empty,
                        title: 'لا توجد مبيعات',
                        subtitle: 'سجّل أول عملية بيع أو وسّع الفترة',
                        primaryActionLabel: 'بيع جديد',
                        onPrimaryAction: () => context.push(GamingRoutes.saleNew),
                        size: MyEmptySize.md,
                      )
                    : RefreshIndicator(
                        onRefresh: () => controller.load(refresh: true),
                        child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.axis == Axis.vertical &&
                              notification.metrics.maxScrollExtent - notification.metrics.pixels <= 240) {
                            controller.loadMore();
                          }
                          return false;
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: state.filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final s = state.filtered[i];
                            return GcListCard(
                              onTap: () => showModalBottomSheet<void>(
                                context: context,
                                showDragHandle: true,
                                backgroundColor: GcColors.panel,
                                builder: (_) => _SaleDetailSheet(sale: s),
                              ),
                              child: Row(
                                children: [
                                  GcIconBadge(
                                    emoji: s.gamingSessionId == null ? '🧾' : '🎮',
                                    color: s.gamingSessionId == null ? GcColors.purple : GcColors.cyan,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('بيع #${s.saleNumber}', style: gcText(size: 14, weight: FontWeight.w700)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${fmt.format(s.saleDateTimeUtc.toLocal())}'
                                          '${s.gamingSessionId == null ? ' · مستقل' : ' · مرتبط بجلسة'}',
                                          style: gcText(size: 11, color: GcColors.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    GamingFormatters.money(s.totalAmount),
                                    style: gcText(size: 13.5, weight: FontWeight.w700, color: GcColors.blue),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaleDetailSheet extends StatelessWidget {
  const _SaleDetailSheet({required this.sale});

  final SaleDto sale;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'تفاصيل البيع #${sale.saleNumber}',
            style: gcText(size: 18, weight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...sale.items.map(
            (it) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.itemName, style: gcText(size: 13.5, weight: FontWeight.w600)),
                        Text(
                          '${it.category.labelAr} × ${it.quantity}',
                          style: gcText(size: 11.5, color: GcColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Text(GamingFormatters.money(it.lineTotal), style: gcText(size: 13)),
                ],
              ),
            ),
          ),
          const Divider(color: GcColors.line),
          Text(
            'الإجمالي: ${GamingFormatters.money(sale.totalAmount)}',
            textAlign: TextAlign.end,
            style: gcText(size: 15, weight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
