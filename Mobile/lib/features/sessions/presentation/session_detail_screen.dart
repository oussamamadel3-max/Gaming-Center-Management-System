import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/my_empty_state.dart';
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
    final theme = Theme.of(context);
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm', 'en');

    if (state.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الجلسة')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state.session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الجلسة')),
        body: MyEmptyState.error(
          subtitle: state.errorMessage ?? 'تعذّر تحميل الجلسة',
          onRetry: () => ref
              .read(sessionDetailControllerProvider(sessionId).notifier)
              .load(),
          size: MyEmptySize.lg,
        ),
      );
    }

    final session = state.session!;
    final duration = session.duration;

    return Scaffold(
      appBar: AppBar(
        title: Text(session.deviceName),
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(sessionDetailControllerProvider(sessionId).notifier).load(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _StatusBanner(status: session.status, theme: theme),
            const SizedBox(height: 16),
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
            const SizedBox(height: 24),
            Text(
              'مبيعات مرتبطة بالجلسة',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'إجمالي المبيعات: ${SessionFormatters.money(state.linkedSalesTotal)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            if (state.linkedSales.isEmpty)
              const MyEmptyState(
                type: MyEmptyType.empty,
                title: 'لا مبيعات مرتبطة',
                subtitle: 'لم تُسجَّل مبيعات على هذه الجلسة',
                size: MyEmptySize.sm,
              )
            else
              ...state.linkedSales.map(
                (sale) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('بيع #${sale.saleNumber}'),
                    subtitle: Text(
                      dateFmt.format(sale.saleDateTimeUtc.toLocal()),
                    ),
                    trailing: Text(
                      SessionFormatters.money(sale.totalAmount),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(
                      'الإجمالي (لعب + مبيعات)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      SessionFormatters.money(state.grandTotal),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status, required this.theme});

  final SessionStatus status;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final color = status == SessionStatus.active
        ? Colors.orange.shade100
        : theme.colorScheme.secondaryContainer;
    final onColor = status == SessionStatus.active
        ? Colors.orange.shade900
        : theme.colorScheme.onSecondaryContainer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.labelAr,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          color: onColor,
          fontWeight: FontWeight.bold,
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
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}