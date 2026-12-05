import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/sync/data_revision.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/design/gaming_design.dart';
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
    this.summary,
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

  /// Income/outgoings/net-profit summary, fetched alongside [kind]'s own
  /// detail (via the same existing `profit` report endpoint) regardless of
  /// which report type is selected, so the "ملخص الأداء" panel shows for
  /// all four report kinds, matching the HTML reference. Not fetched twice
  /// when `kind == ReportKind.profit` — [profit] is reused for both.
  final ProfitReportDto? summary;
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

    // Always fetch the income/outgoings/net-profit summary, regardless of
    // the selected report kind, so "ملخص الأداء" shows on every report type.
    final summaryResult = await useCases.profit(range.from, range.to);
    final summary = summaryResult is Success<ProfitReportDto>
        ? summaryResult.data
        : null;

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
                summary: summary,
              )
            : ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                summary: summary,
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
                summary: summary,
              )
            : ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                summary: summary,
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
                summary: summary,
              )
            : ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                summary: summary,
                errorMessage:
                    (r as Failure_<OutgoingsReportDto>).failure.message,
              );
      case ReportKind.profit:
        // Same endpoint as the summary fetch above — reuse it, no double fetch.
        state = summaryResult is Success<ProfitReportDto>
            ? ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                profit: summaryResult.data,
                summary: summaryResult.data,
              )
            : ReportsUiState(
                kind: state.kind,
                period: state.period,
                customFrom: state.customFrom,
                customTo: state.customTo,
                errorMessage:
                    (summaryResult as Failure_<ProfitReportDto>).failure.message,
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

/// Reports screen (`FR-020`–`FR-023`). Matches the HTML reference: the
/// "ملخص الأداء" (income/outgoings/net-profit) summary panel always shows,
/// regardless of the selected report type — [ReportsController.load] fetches
/// it via the existing profit-report endpoint alongside whichever report
/// kind is selected (reusing the same call when the kind is itself profit,
/// so no endpoint is ever called twice for one `load()`).
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const ReportsScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reportsControllerProvider);
    final controller = ref.read(reportsControllerProvider.notifier);
    listenForDataRevision(ref, () => controller.load());

    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const GcFloatingNav(index: 4),
      body: GcBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              const GcHeaderRow(
                title: 'التقارير',
                subtitle: 'ملخص الأداء وتقارير مفصّلة',
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: GcChipsRow(
                  chips: [
                    for (final k in ReportKind.values)
                      GcChipData(
                        label: k.labelAr,
                        selected: state.kind == k,
                        onTap: () => controller.setKind(k),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: GcChipsRow(
                  chips: [
                    for (final p in ReportPeriod.values)
                      GcChipData(
                        label: p.labelAr,
                        selected: state.period == p,
                        onTap: () async {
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
              ),
              const SizedBox(height: 18),
              if (state.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (state.errorMessage != null)
                MyEmptyState.error(
                  subtitle: state.errorMessage!,
                  onRetry: controller.load,
                  size: MyEmptySize.md,
                )
              else ...[
                if (state.summary != null) _SummaryPanel(profit: state.summary!),
                const SizedBox(height: 16),
                ..._body(state),
              ],
            ],
          ),
        ),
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
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GcListCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.deviceName, style: gcText(size: 13.5, weight: FontWeight.w700)),
                          Text('${d.count} جلسة', style: gcText(size: 11, color: GcColors.muted)),
                        ],
                      ),
                    ),
                    Text(GamingFormatters.money(d.revenue), style: gcText(size: 13, weight: FontWeight.w700)),
                  ],
                ),
              ),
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
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GcListCard(
                child: Row(
                  children: [
                    Expanded(child: Text(c.category, style: gcText(size: 13.5, weight: FontWeight.w600))),
                    Text(GamingFormatters.money(c.amount), style: gcText(size: 13, weight: FontWeight.w700)),
                  ],
                ),
              ),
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
        Expanded(child: Text(label, style: gcText(size: 13, color: GcColors.muted))),
        Text(value, style: gcText(size: 13.5, weight: FontWeight.w700)),
      ],
    ),
  );
}

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.profit});

  final ProfitReportDto profit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: GcColors.brand,
      ),
      child: Column(
        children: [
          Text('ملخص الأداء', style: gcText(size: 15, weight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryItem(
                  label: 'الوارد',
                  value: GamingFormatters.money(profit.totalIncome),
                ),
              ),
              Expanded(
                child: _SummaryItem(
                  label: 'الصادر',
                  value: GamingFormatters.money(profit.totalOutgoings),
                ),
              ),
              Expanded(
                child: _SummaryItem(
                  label: 'صافي الربح',
                  value: GamingFormatters.money(profit.netProfit),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: gcText(size: 15, weight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 2),
        Text(label, style: gcText(size: 11, color: Colors.white70)),
      ],
    );
  }
}
