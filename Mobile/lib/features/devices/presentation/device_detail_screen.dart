import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../application/device_providers.dart';
import 'device_detail_controller.dart';
import 'device_formatters.dart';
import 'widgets/device_form_sheet.dart';
import 'widgets/device_status_chip.dart';
import 'widgets/elapsed_timer_text.dart';

/// Device detail (`FR-006`–`FR-008`, SRS §10.1.2 "تفاصيل الجهاز").
class DeviceDetailScreen extends ConsumerWidget {
  const DeviceDetailScreen({super.key, required this.deviceId});

  final String deviceId;

  static Widget builder(BuildContext context, GoRouterState state) {
    final id = state.pathParameters['id'] ?? '';
    return DeviceDetailScreen(deviceId: id);
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, DeviceDto device) async {
    final form = await showDeviceFormSheet(
      context,
      title: 'تعديل الجهاز',
      initial: device,
      allowStatus: false,
    );
    if (form == null || !context.mounted) return;

    final ok = await ref
        .read(deviceDetailControllerProvider(deviceId).notifier)
        .updateDevice(
          name: form.name,
          type: form.deviceType,
          hourlyRate: form.indicativeHourlyRate,
        );
    if (!ok && context.mounted) {
      final err = ref.read(deviceDetailControllerProvider(deviceId)).actionError;
      if (err != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  Future<void> _changeStatus(
    BuildContext context,
    WidgetRef ref,
    DeviceDto device,
  ) async {
    if (device.status == DeviceStatus.busy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أنهِ الجلسة النشطة أولاً قبل تغيير الحالة.'),
        ),
      );
      return;
    }

    final next = await showModalBottomSheet<DeviceStatus>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text(
                  'تغيير الحالة',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ...DeviceStatus.manualSelectable.map(
                (s) => ListTile(
                  title: Text(s.labelAr),
                  trailing: device.status == s
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.pop(ctx, s),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (next == null || !context.mounted) return;

    final ok = await ref
        .read(deviceDetailControllerProvider(deviceId).notifier)
        .changeStatus(next);
    if (!ok && context.mounted) {
      final err = ref.read(deviceDetailControllerProvider(deviceId)).actionError;
      if (err != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(deviceDetailControllerProvider(deviceId));
    final theme = Theme.of(context);
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm', 'en');

    if (state.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الجهاز')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state.device == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الجهاز')),
        body: MyEmptyState.error(
          subtitle: state.errorMessage ?? 'تعذّر تحميل الجهاز',
          onRetry: () =>
              ref.read(deviceDetailControllerProvider(deviceId).notifier).load(),
          size: MyEmptySize.lg,
        ),
      );
    }

    final device = state.device!;
    final active = state.activeSession;

    return Scaffold(
      appBar: AppBar(
        title: Text(device.name),
        actions: [
          IconButton(
            tooltip: 'تعديل',
            onPressed: state.isSaving
                ? null
                : () => _edit(context, ref, device),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(deviceDetailControllerProvider(deviceId).notifier).load(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Row(
              children: [
                DeviceStatusChip(status: device.status),
                const Spacer(),
                Text(
                  device.deviceType.labelAr,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _InfoRow(
              label: 'سعر الساعة الاسترشادي',
              value: '${DeviceFormatters.money(device.indicativeHourlyRate)} / ساعة',
            ),
            _InfoRow(
              label: 'تاريخ الإضافة',
              value: dateFmt.format(device.createdAtUtc.toLocal()),
            ),
            if (device.status == DeviceStatus.busy && active != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.timer_outlined),
                      const SizedBox(width: 8),
                      const Text('الوقت المنقضي'),
                      const Spacer(),
                      ElapsedTimerText(session: active),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (device.status == DeviceStatus.available)
              FilledButton.icon(
                onPressed: () =>
                    context.push(GamingRoutes.deviceSession(device.id)),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('بدء جلسة'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              )
            else if (device.status == DeviceStatus.busy && active != null)
              FilledButton.tonalIcon(
                onPressed: () =>
                    context.push(GamingRoutes.deviceSession(device.id)),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('فتح الجلسة النشطة'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              )
            else
              Text(
                'لا يمكن بدء جلسة على جهاز ${device.status.labelAr}.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: state.isSaving
                  ? null
                  : () => _changeStatus(context, ref, device),
              icon: const Icon(Icons.swap_horiz_rounded),
              label: const Text('تغيير الحالة'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'سجل الجلسات',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'إجمالي إيراد اللعب: ${DeviceFormatters.money(state.playRevenueTotal)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            if (state.sessions.isEmpty)
              const MyEmptyState(
                type: MyEmptyType.empty,
                title: 'لا توجد جلسات بعد',
                subtitle: 'ستظهر هنا جلسات هذا الجهاز',
                size: MyEmptySize.sm,
              )
            else
              ...state.sessions.map(
                (s) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(s.status.labelAr),
                    subtitle: Text(
                      '${dateFmt.format(s.startTimeUtc.toLocal())}'
                      '${s.endTimeUtc == null ? '' : ' → ${dateFmt.format(s.endTimeUtc!.toLocal())}'}',
                    ),
                    trailing: Text(
                      s.manualPlayCost == null
                          ? '—'
                          : DeviceFormatters.money(s.manualPlayCost!),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () =>
                        context.push(GamingRoutes.sessionDetail(s.id)),
                  ),
                ),
              ),
          ],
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
