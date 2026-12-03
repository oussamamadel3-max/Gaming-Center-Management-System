import 'package:app_core/shared/gaming_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../application/sale_providers.dart';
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
    final fmt = DateFormat('yyyy-MM-dd HH:mm', 'en');
    final dateFmt = DateFormat('yyyy-MM-dd', 'en');

    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل المبيعات'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: state.isLoading
                ? null
                : () => controller.load(refresh: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(GamingRoutes.saleNew),
        icon: const Icon(Icons.add),
        label: const Text('بيع جديد'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${dateFmt.format(state.fromUtc.toLocal())}'
                    ' — ${dateFmt.format(state.toUtc.toLocal())}',
                    style: Theme.of(context).textTheme.bodySmall,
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
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: controller.setSearch,
              decoration: const InputDecoration(
                hintText: 'بحث برقم البيع أو اسم المادة',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: state.isLoading && state.sales.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.errorMessage != null && state.sales.isEmpty
                ? MyEmptyState.error(
                    subtitle: state.errorMessage!,
                    onRetry: () => controller.load(),
                    size: MyEmptySize.lg,
                  )
                : state.filtered.isEmpty
                ? MyEmptyState(
                    type: MyEmptyType.empty,
                    title: 'لا توجد مبيعات',
                    subtitle: 'سجّل أول عملية بيع أو وسّع الفترة',
                    primaryActionLabel: 'بيع جديد',
                    onPrimaryAction: () => context.push(GamingRoutes.saleNew),
                    size: MyEmptySize.lg,
                  )
                : RefreshIndicator(
                    onRefresh: () => controller.load(refresh: true),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                      itemCount: state.filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final s = state.filtered[i];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          title: Text('بيع #${s.saleNumber}'),
                          subtitle: Text(
                            '${fmt.format(s.saleDateTimeUtc.toLocal())}'
                            '${s.gamingSessionId == null ? ' · مستقل' : ' · مرتبط بجلسة'}',
                          ),
                          trailing: Text(
                            GamingFormatters.money(s.totalAmount),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onTap: () => showModalBottomSheet<void>(
                            context: context,
                            showDragHandle: true,
                            builder: (_) => _SaleDetailSheet(sale: s),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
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
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 12),
          ...sale.items.map(
            (it) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(it.itemName),
              subtitle: Text('${it.category.labelAr} × ${it.quantity}'),
              trailing: Text(GamingFormatters.money(it.lineTotal)),
            ),
          ),
          const Divider(),
          Text(
            'الإجمالي: ${GamingFormatters.money(sale.totalAmount)}',
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}