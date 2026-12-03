import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/gaming_formatters.dart';
import '../application/report_providers.dart';

class ReportsUiState {
  const ReportsUiState({
    this.isLoading = false,
    this.kind = ReportKind.profit,
    this.period = ReportPeriod.today,
    this.customFrom,
    this.customTo,
    this.sessions,
    this.sales,
    this.outgoings,
    this.profit,
    this.errorMessage,
  });

  final bool isLoading;
  final ReportKind kind;
  final ReportPeriod period;
  final DateTime? customFrom;
  final DateTime? customTo;
  final SessionReportDto? sessions;
  final SalesReportDto? sales;
  final OutgoingsReportDto? outgoings;
  final ProfitReportDto? profit;
  final String? errorMessage;
}

class ReportsController extends Notifier<ReportsUiState> {
  @override
  ReportsUiState build() {
    Future.microtask(load);
    return const ReportsUiState(isLoading: true);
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
    state = ReportsUiState(
      isLoading: true,
      kind: state.kind,
      period: state.period,
      customFrom: state.customFrom,
      customTo: state.customTo,
    );
    final range = _range;
    final useCases = ref.read(reportUseCasesProvider);
    switch (state.kind) {
      case ReportKind.sessions:
        final r = await useCases.sessions(range.from, range.to);
        state = r is Success<SessionReportDto>
            ? ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                sessions: r.data,
              )
            : ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                errorMessage: (r as Failure_<SessionReportDto>).failure.message,
              );
      case ReportKind.sales:
        final r = await useCases.sales(range.from, range.to);
        state = r is Success<SalesReportDto>
            ? ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                sales: r.data,
              )
            : ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                errorMessage: (r as Failure_<SalesReportDto>).failure.message,
              );
      case ReportKind.outgoings:
        final r = await useCases.outgoings(range.from, range.to);
        state = r is Success<OutgoingsReportDto>
            ? ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                outgoings: r.data,
              )
            : ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                errorMessage:
                    (r as Failure_<OutgoingsReportDto>).failure.message,
              );
      case ReportKind.profit:
        final r = await useCases.profit(range.from, range.to);
        state = r is Success<ProfitReportDto>
            ? ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                profit: r.data,
              )
            : ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                errorMessage: (r as Failure_<ProfitReportDto>).failure.message,
              );
    }
  }

  void setKind(ReportKind k) {
    state = ReportsUiState(
      kind: k,
      period: state.period,
      customFrom: state.customFrom,
      customTo: state.customTo,
    );
    load();
  }

  void setPeriod(ReportPeriod p) {
    state = ReportsUiState(
      kind: state.kind,
      period: p,
      customFrom: state.customFrom,
      customTo: state.customTo,
    );
    load();
  }

  Future<void> setCustom(DateTime from, DateTime to) async {
    state = ReportsUiState(
      kind: state.kind,
      period: ReportPeriod.custom,
      customFrom: from,
      customTo: to,
    );
    await load();
  }
}

final reportsControllerProvider =
    NotifierProvider<ReportsController, ReportsUiState>(ReportsController.new);

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const ReportsScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reportsControllerProvider);
    final controller = ref.read(reportsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('التقارير')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in ReportKind.values)
                ChoiceChip(
                  label: Text(k.labelAr),
                  selected: state.kind == k,
                  onSelected: (_) => controller.setKind(k),
                ),
            ],
          ),
          const SizedBox(height: 8),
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
                          start: now.subtract(const Duration(days: 7)),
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
          const SizedBox(height: 16),
          if (state.isLoading)
            const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ))
          else if (state.errorMessage != null)
            MyEmptyState.error(
              subtitle: state.errorMessage!,
              onRetry: controller.load,
            )
          else
            ..._body(state),
        ],
      ),
    );
  }

  List<Widget> _body(ReportsUiState state) {
    switch (state.kind) {
      case ReportKind.sessions:
        final s = state.sessions!;
        return [
          _line('عدد الجلسات', '${s.sessionCount}'),
          _line('إيراد اللعب', GamingFormatters.money(s.totalPlayRevenue)),
          const SizedBox(height: 8),
          ...s.byDevice.map(
            (d) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(d.deviceName),
              subtitle: Text('${d.count} جلسة'),
              trailing: Text(GamingFormatters.money(d.revenue)),
            ),
          ),
        ];
      case ReportKind.sales:
        final s = state.sales!;
        return [
          _line('إجمالي المبيعات', GamingFormatters.money(s.totalSales)),
          _line('مرتبطة بجلسات', GamingFormatters.money(s.sessionLinkedSales)),
          _line('مستقلة', GamingFormatters.money(s.independentSales)),
          const SizedBox(height: 8),
          ...s.byCategory.map(
            (c) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(c.category),
              trailing: Text(GamingFormatters.money(c.amount)),
            ),
          ),
        ];
      case ReportKind.outgoings:
        final o = state.outgoings!;
        return [
          _line('المشتريات', GamingFormatters.money(o.totalPurchases)),
          _line('المصاريف', GamingFormatters.money(o.totalExpenses)),
          _line('إجمالي الصادر', GamingFormatters.money(o.totalOutgoings)),
        ];
      case ReportKind.profit:
        final p = state.profit!;
        return [
          _line('إيراد اللعب', GamingFormatters.money(p.playRevenue)),
          _line('إيراد المبيعات', GamingFormatters.money(p.salesRevenue)),
          _line('إجمالي الوارد', GamingFormatters.money(p.totalIncome)),
          _line('المشتريات', GamingFormatters.money(p.totalPurchases)),
          _line('المصاريف', GamingFormatters.money(p.totalExpenses)),
          _line('إجمالي الصادر', GamingFormatters.money(p.totalOutgoings)),
          _line('صافي الربح', GamingFormatters.money(p.netProfit)),
        ];
    }
  }

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}
