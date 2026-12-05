import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/sync/data_revision.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/design/gaming_design.dart';
import '../../../shared/gaming_formatters.dart';
import '../../expenses/presentation/expenses_screen.dart';
import 'purchases_screen.dart';

enum _UnifiedKind { purchase, expense }

enum _UnifiedFilter { all, purchases, expenses }

class _UnifiedRow {
  const _UnifiedRow({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.dateTimeUtc,
  });

  final _UnifiedKind kind;
  final String title;
  final String subtitle;
  final double amount;
  final DateTime dateTimeUtc;
}

/// Unified "المشتريات والمصاريف" tab (`TASK-031`, Stage 2 of the HTML-matched
/// redesign): a single presentation-layer screen combining Purchases and
/// Expenses into one list with filter chips, while each type keeps calling
/// its own separate existing API via [purchasesControllerProvider] /
/// [expensesControllerProvider] — no backend change.
class PurchasesExpensesScreen extends ConsumerStatefulWidget {
  const PurchasesExpensesScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const PurchasesExpensesScreen();

  @override
  ConsumerState<PurchasesExpensesScreen> createState() =>
      _PurchasesExpensesScreenState();
}

class _PurchasesExpensesScreenState
    extends ConsumerState<PurchasesExpensesScreen> {
  _UnifiedFilter _filter = _UnifiedFilter.all;
  String _search = '';

  Future<void> _pickAddKind(BuildContext context, WidgetRef ref) async {
    final kind = await showModalBottomSheet<_UnifiedKind>(
      context: context,
      showDragHandle: true,
      backgroundColor: GcColors.panel,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const GcIconBadge(emoji: '📦', color: GcColors.orange),
              title: const Text('شراء جديد'),
              onTap: () => Navigator.pop(ctx, _UnifiedKind.purchase),
            ),
            ListTile(
              leading: const GcIconBadge(emoji: '⚡', color: GcColors.purple),
              title: const Text('مصروف تشغيلي جديد'),
              onTap: () => Navigator.pop(ctx, _UnifiedKind.expense),
            ),
          ],
        ),
      ),
    );
    if (kind == null || !context.mounted) return;
    if (kind == _UnifiedKind.purchase) {
      await showAddPurchaseSheet(context, ref);
    } else {
      await showAddExpenseSheet(context, ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchases = ref.watch(purchasesControllerProvider);
    final expenses = ref.watch(expensesControllerProvider);
    listenForDataRevision(ref, () {
      ref.read(purchasesControllerProvider.notifier).load();
      ref.read(expensesControllerProvider.notifier).load();
    });
    final fmt = DateFormat('yyyy-MM-dd HH:mm', 'en');

    final isLoading = purchases.isLoading || expenses.isLoading;
    final loadError = purchases.errorMessage ?? expenses.errorMessage;

    final rows = <_UnifiedRow>[
      ...purchases.items.map(
        (p) => _UnifiedRow(
          kind: _UnifiedKind.purchase,
          title: p.itemName,
          subtitle: p.category.labelAr,
          amount: p.totalPaidAmount,
          dateTimeUtc: p.purchaseDateTimeUtc,
        ),
      ),
      ...expenses.items.map(
        (e) => _UnifiedRow(
          kind: _UnifiedKind.expense,
          title: e.category.labelAr,
          subtitle: 'مصروف تشغيلي',
          amount: e.amount,
          dateTimeUtc: e.expenseDateTimeUtc,
        ),
      ),
    ]..sort((a, b) => b.dateTimeUtc.compareTo(a.dateTimeUtc));

    final q = _search.trim().toLowerCase();
    final filtered = rows.where((r) {
      final matchesFilter = switch (_filter) {
        _UnifiedFilter.all => true,
        _UnifiedFilter.purchases => r.kind == _UnifiedKind.purchase,
        _UnifiedFilter.expenses => r.kind == _UnifiedKind.expense,
      };
      final matchesSearch = q.isEmpty || r.title.toLowerCase().contains(q);
      return matchesFilter && matchesSearch;
    }).toList();

    final purchasesTotal = purchases.items.fold(0.0, (s, p) => s + p.totalPaidAmount);
    final expensesTotal = expenses.items.fold(0.0, (s, e) => s + e.amount);

    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const GcFloatingNav(index: 3),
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
                      title: 'المشتريات والمصاريف',
                      subtitle: 'آخر 30 يوم',
                      action: GcHeaderButton(
                        label: '＋ إضافة',
                        onPressed: () => _pickAddKind(context, ref),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        GcMiniMetric(
                          label: 'مشتريات الشهر',
                          value: GamingFormatters.money(purchasesTotal),
                          accent: GcColors.orange,
                        ),
                        const SizedBox(width: 10),
                        GcMiniMetric(
                          label: 'مصاريف الشهر',
                          value: GamingFormatters.money(expensesTotal),
                          accent: GcColors.purple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GcSearchField(
                      hintText: '⌕ بحث بالاسم أو التصنيف...',
                      onChanged: (v) => setState(() => _search = v),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: GcChipsRow(
                        chips: [
                          GcChipData(
                            label: 'الكل',
                            selected: _filter == _UnifiedFilter.all,
                            onTap: () => setState(() => _filter = _UnifiedFilter.all),
                          ),
                          GcChipData(
                            label: 'مشتريات',
                            selected: _filter == _UnifiedFilter.purchases,
                            onTap: () => setState(() => _filter = _UnifiedFilter.purchases),
                          ),
                          GcChipData(
                            label: 'مصاريف تشغيلية',
                            selected: _filter == _UnifiedFilter.expenses,
                            onTap: () => setState(() => _filter = _UnifiedFilter.expenses),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : loadError != null && rows.isEmpty
                    ? MyEmptyState.error(
                        subtitle: loadError,
                        onRetry: () {
                          ref.read(purchasesControllerProvider.notifier).load();
                          ref.read(expensesControllerProvider.notifier).load();
                        },
                        size: MyEmptySize.md,
                      )
                    : filtered.isEmpty
                    ? MyEmptyState(
                        type: MyEmptyType.empty,
                        title: 'لا توجد سجلات',
                        subtitle: 'أضف أول عملية شراء أو مصروف',
                        primaryActionLabel: 'إضافة',
                        onPrimaryAction: () => _pickAddKind(context, ref),
                        size: MyEmptySize.md,
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          await Future.wait([
                            ref.read(purchasesControllerProvider.notifier).load(),
                            ref.read(expensesControllerProvider.notifier).load(),
                          ]);
                        },
                        child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.axis == Axis.vertical &&
                              notification.metrics.maxScrollExtent - notification.metrics.pixels <= 240) {
                            ref.read(purchasesControllerProvider.notifier).loadMore();
                            ref.read(expensesControllerProvider.notifier).loadMore();
                          }
                          return false;
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final r = filtered[i];
                            final isPurchase = r.kind == _UnifiedKind.purchase;
                            return GcListCard(
                              child: Row(
                                children: [
                                  GcIconBadge(
                                    emoji: isPurchase ? '📦' : '⚡',
                                    color: isPurchase ? GcColors.orange : GcColors.purple,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(r.title, style: gcText(size: 14, weight: FontWeight.w700)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${r.subtitle} · ${fmt.format(r.dateTimeUtc.toLocal())}',
                                          style: gcText(size: 11, color: GcColors.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    GamingFormatters.money(r.amount),
                                    style: gcText(
                                      size: 13.5,
                                      weight: FontWeight.w700,
                                      color: isPurchase ? GcColors.orange : GcColors.purple,
                                    ),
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
