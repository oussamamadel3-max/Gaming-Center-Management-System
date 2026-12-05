import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/design/gaming_design.dart';
import '../application/session_providers.dart';
import 'session_detail_controller.dart';
import 'session_formatters.dart';

/// تفاصيل جلسة (`SRS §10.1.2` — `/home/sessions/:id`).
class SessionDetailScreen extends ConsumerWidget {
  const SessionDetailScreen({super.key, required this.sessionId});

  final String sessionId;

  static Widget builder(BuildContext context, GoRouterState state) {
    final id = state.pathParameters['id'] ?? '';
    return SessionDetailScreen(sessionId: id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionDetailControllerProvider(sessionId));
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm', 'en');

    if (state.isLoading) {
      return Scaffold(
        backgroundColor: GcColors.bg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state.session == null) {
      return Scaffold(
        backgroundColor: GcColors.bg,
        body: GcBackground(
          child: SafeArea(
            child: MyEmptyState.error(
              subtitle: state.errorMessage ?? 'تعذّر تحميل الجلسة',
              onRetry: () => ref
                  .read(sessionDetailControllerProvider(sessionId).notifier)
                  .load(),
              size: MyEmptySize.lg,
            ),
          ),
        ),
      );
    }

    final session = state.session!;
    final duration = session.duration;
    final statusColor =
        session.status == SessionStatus.active ? GcColors.orange : GcColors.green;

    return Scaffold(
      backgroundColor: GcColors.bg,
      body: GcBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () => ref
                .read(sessionDetailControllerProvider(sessionId).notifier)
                .load(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                TextButton.icon(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('رجوع'),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: GcColors.line),
                    color: GcColors.panel,
                  ),
                  child: Column(
                    children: [
                      Text(session.deviceName, style: gcText(size: 18, weight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      GcTag(label: session.status.labelAr, color: statusColor),
                      const SizedBox(height: 14),
                      _InfoRow(label: 'نوع الجهاز', value: session.deviceType.labelAr),
                      _InfoRow(
                        label: 'وقت البداية',
                        value: dateFmt.format(session.startTimeUtc.toLocal()),
                      ),
                      _InfoRow(
                        label: 'وقت النهاية',
                        value: session.endTimeUtc == null
                            ? '—'
                            : dateFmt.format(session.endTimeUtc!.toLocal()),
                      ),
                      _InfoRow(
                        label: 'المدة',
                        value: duration == null
                            ? '—'
                            : SessionFormatters.elapsed(duration),
                      ),
                      _InfoRow(
                        label: 'تكلفة اللعب',
                        value: session.manualPlayCost == null
                            ? '—'
                            : SessionFormatters.money(session.manualPlayCost!),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text('مبيعات مرتبطة بالجلسة', style: gcText(size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  'إجمالي المبيعات: ${SessionFormatters.money(state.linkedSalesTotal)}',
                  style: gcText(size: 12.5, weight: FontWeight.w600, color: GcColors.blue),
                ),
                const SizedBox(height: 12),
                if (state.linkedSales.isEmpty)
                  const MyEmptyState(
                    type: MyEmptyType.empty,
                    title: 'لا مبيعات مرتبطة',
                    subtitle: 'لم تُسجَّل مبيعات على هذه الجلسة',
                    size: MyEmptySize.sm,
                  )
                else
                  ...state.linkedSales.map(
                    (sale) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GcListCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('بيع #${sale.saleNumber}', style: gcText(size: 13, weight: FontWeight.w700)),
                                  Text(
                                    dateFmt.format(sale.saleDateTimeUtc.toLocal()),
                                    style: gcText(size: 11, color: GcColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              SessionFormatters.money(sale.totalAmount),
                              style: gcText(size: 13.5, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: GcColors.brand,
                  ),
                  child: Row(
                    children: [
                      Text(
                        'الإجمالي (لعب + مبيعات)',
                        style: gcText(size: 13.5, weight: FontWeight.w600, color: Colors.white),
                      ),
                      const Spacer(),
                      Text(
                        SessionFormatters.money(state.grandTotal),
                        style: gcText(size: 16, weight: FontWeight.w800, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: gcText(size: 12.5, color: GcColors.muted)),
          ),
          Text(value, style: gcText(size: 12.5, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}
