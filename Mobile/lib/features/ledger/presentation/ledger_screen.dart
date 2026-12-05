import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/sync/data_revision.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/gaming_formatters.dart';
import '../application/ledger_providers.dart';

class LedgerUiState {
  const LedgerUiState({
    this.isLoading = true,
    this.period = ReportPeriod.today,
    this.typeFilter,
    this.customFrom,
    this.customTo,
    this.data,
    this.errorMessage,
  });

  final bool isLoading;
  final ReportPeriod period;
  final LedgerTransactionType? typeFilter;
  final DateTime? customFrom;
  final DateTime? customTo;
  final LedgerDto? data;
  final String? errorMessage;
}

class LedgerController extends Notifier<LedgerUiState> {
  @override
  LedgerUiState build() {
    Future.microtask(load);
    return const LedgerUiState();
  }

  ({DateTime from, DateTime to}) get _range {
    if (state.period == ReportPeriod.custom &&
        state.customFrom != null &&
        state.customTo != null) {
      return (from: state.customFrom!, to: state.customTo!);
    }
    return state.period.requiredRangeUtc();
  }

  Future<void> load() async {
    state = LedgerUiState(
      isLoading: true,
      period: state.period,
      typeFilter: state.typeFilter,
      customFrom: state.customFrom,
      customTo: state.customTo,
      data: state.data,
    );
    final range = _range;
    final result = await ref
        .read(ledgerUseCasesProvider)
        .load(
          fromUtc: range.from,
          toUtc: range.to,
          type: state.typeFilter,
        );
    switch (result) {
      case Success(:final data):
        state = LedgerUiState(
          period: state.period,
          typeFilter: state.typeFilter,
          customFrom: state.customFrom,
          customTo: state.customTo,
          data: data,
        );
      case Failure_(:final failure):
        state = LedgerUiState(
          period: state.period,
          typeFilter: state.typeFilter,
          customFrom: state.customFrom,
          customTo: state.customTo,
          data: state.data,
          errorMessage: failure.message,
        );
    }
  }

  void setPeriod(ReportPeriod p) {
    state = LedgerUiState(
      period: p,
      typeFilter: state.typeFilter,
      customFrom: state.customFrom,
      customTo: state.customTo,
      data: state.data,
    );
    load();
  }

  Future<void> setCustom(DateTime from, DateTime to) async {
    state = LedgerUiState(
      period: ReportPeriod.custom,
      typeFilter: state.typeFilter,
      customFrom: from,
      customTo: to,
      data: state.data,
    );
    await load();
  }

  void setType(LedgerTransactionType? t) {
    state = LedgerUiState(
      period: state.period,
      typeFilter: t,
      customFrom: state.customFrom,
      customTo: state.customTo,
      data: state.data,
    );
    load();
  }
}

final ledgerControllerProvider =
    NotifierProvider<LedgerController, LedgerUiState>(LedgerController.new);

class LedgerScreen extends ConsumerWidget {
  const LedgerScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const LedgerScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ledgerControllerProvider);
    final controller = ref.read(ledgerControllerProvider.notifier);
    listenForDataRevision(ref, () => controller.load());
    final data = state.data;
    final fmt = DateFormat('yyyy-MM-dd HH:mm', 'en');

    return Scaffold(
      appBar: AppBar(title: const Text('الوارد والصادر')),
      body: state.isLoading && data == null
          ? const Center(child: CircularProgressIndicator())
          : state.errorMessage != null && data == null
          ? MyEmptyState.error(
              subtitle: state.errorMessage!,
              onRetry: controller.load,
              size: MyEmptySize.lg,
            )
          : RefreshIndicator(
              onRefresh: controller.load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final p in ReportPeriod.values)
                          ChoiceChip(
                            label: Text(p.labelAr),
                            selected: state.period == p,
                            onSelected: (_) async {
                              if (p == ReportPeriod.custom) {
                                final now = DateTime.now();
                                final range = await showDateRangePicker(
                                  context: context,
                                  firstDate: DateTime(now.year - 5),
                                  lastDate: DateTime(now.year + 1),
                                  initialDateRange: DateTimeRange(
                                    start: now.subtract(
                                      const Duration(days: 7),
                                    ),
                                    end: now,
                                  ),
                                );
                                if (range != null) {
                                  await controller.setCustom(
                                    DateTime.utc(
                                      range.start.year,
                                      range.start.month,
                                      range.start.day,
                                    ),
                                    DateTime.utc(
                                      range.end.year,
                                      range.end.month,
                                      range.end.day,
                                      23,
                                      59,
                                      59,
                                    ),
                                  );
                                }
                              } else {
                                controller.setPeriod(p);
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('كل الأنواع'),
                          selected: state.typeFilter == null,
                          onSelected: (_) => controller.setType(null),
                        ),
                        ...LedgerTransactionType.values.map(
                          (t) => FilterChip(
                            label: Text(t.labelAr),
                            selected: state.typeFilter == t,
                            onSelected: (sel) =>
                                controller.setType(sel ? t : null),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _Subtotal(
                      label: 'إيراد اللعب',
                      value: data?.totalPlaySessionIncome ?? 0,
                    ),
                    _Subtotal(
                      label: 'إيراد المبيعات',
                      value: data?.totalSalesIncome ?? 0,
                    ),
                    _Subtotal(
                      label: 'المشتريات',
                      value: data?.totalPurchases ?? 0,
                    ),
                    _Subtotal(
                      label: 'المصاريف التشغيلية',
                      value: data?.totalOperationalExpenses ?? 0,
                    ),
                    const Divider(),
                    _Subtotal(
                      label: 'صافي الربح',
                      value: data?.netProfit ?? 0,
                      emphasize: true,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'الحركات',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if ((data?.entries ?? const []).isEmpty)
                      const MyEmptyState(
                        type: MyEmptyType.empty,
                        title: 'لا حركات في الفترة',
                        size: MyEmptySize.sm,
                      )
                    else
                      ...data!.entries.map(
                        (e) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(e.type.labelAr),
                          subtitle: Text(
                            '${fmt.format(e.dateUtc.toLocal())} · ${e.description}',
                          ),
                          trailing: Text(
                            GamingFormatters.money(e.amount),
                            style: const TextStyle(fontWeight: FontWeight.w700),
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

class _Subtotal extends StatelessWidget {
  const _Subtotal({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final double value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            GamingFormatters.money(value),
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              color: emphasize ? Theme.of(context).colorScheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}
