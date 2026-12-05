import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/design/gaming_design.dart';
import '../application/device_providers.dart';
import 'device_detail_controller.dart';
import 'device_formatters.dart';
import 'widgets/device_form_sheet.dart';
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
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm', 'en');

    if (state.isLoading) {
      return Scaffold(
        backgroundColor: GcColors.bg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state.device == null) {
      return Scaffold(
        backgroundColor: GcColors.bg,
        body: GcBackground(
          child: SafeArea(
            child: MyEmptyState.error(
              subtitle: state.errorMessage ?? 'تعذّر تحميل الجهاز',
              onRetry: () =>
                  ref.read(deviceDetailControllerProvider(deviceId).notifier).load(),
              size: MyEmptySize.lg,
            ),
          ),
        ),
      );
    }

    final device = state.device!;
    final active = state.activeSession;
    final statusColor = switch (device.status) {
      DeviceStatus.available => GcColors.green,
      DeviceStatus.busy => GcColors.orange,
      DeviceStatus.maintenance => GcColors.purple,
      DeviceStatus.disabled => const Color(0xFFFF5177),
    };

    return Scaffold(
      backgroundColor: GcColors.bg,
      body: GcBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () => ref
                .read(deviceDetailControllerProvider(deviceId).notifier)
                .load(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('رجوع للأجهزة'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: state.isSaving ? null : () => _edit(context, ref, device),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('تعديل'),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: const Color(0xFF30406E)),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF131B3E), Color(0xFF0B1026)],
                    ),
                  ),
                  child: Column(
                    children: [
                      GcIconBadge(
                        emoji: device.deviceType == DeviceType.pc ? '🖥️' : '🎮',
                        color: GcColors.blue,
                        size: 56,
                      ),
                      const SizedBox(height: 10),
                      Text(device.name, style: gcText(size: 21, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(device.deviceType.labelAr, style: gcText(size: 12.5, color: GcColors.muted)),
                      const SizedBox(height: 10),
                      GcTag(label: device.status.labelAr, color: statusColor),
                      if (device.status == DeviceStatus.busy && active != null) ...[
                        const SizedBox(height: 14),
                        ElapsedTimerText(session: active),
                        const SizedBox(height: 4),
                        Text(
                          'الوقت المنقضي في الجلسة الحالية',
                          style: gcText(size: 11, color: GcColors.muted),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    GcMiniMetric(
                      label: 'سعر الساعة الاسترشادي',
                      value: DeviceFormatters.money(device.indicativeHourlyRate),
                    ),
                    const SizedBox(width: 10),
                    GcMiniMetric(
                      label: 'إجمالي إيراد اللعب',
                      value: DeviceFormatters.money(state.playRevenueTotal),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('الإجراءات', style: gcText(size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                if (device.status == DeviceStatus.available)
                  GcPrimaryButton(
                    label: '▶ بدء جلسة',
                    onPressed: () => context.push(GamingRoutes.deviceSession(device.id)),
                  )
                else if (device.status == DeviceStatus.busy && active != null)
                  GcPrimaryButton(
                    label: 'فتح الجلسة النشطة',
                    onPressed: () => context.push(GamingRoutes.deviceSession(device.id)),
                  )
                else
                  Text(
                    'لا يمكن بدء جلسة على جهاز ${device.status.labelAr}.',
                    style: gcText(size: 12.5, color: GcColors.muted),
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
                const SizedBox(height: 22),
                Text('آخر الجلسات', style: gcText(size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  'إجمالي إيراد اللعب: ${DeviceFormatters.money(state.playRevenueTotal)}',
                  style: gcText(size: 12.5, weight: FontWeight.w600, color: GcColors.blue),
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
                  Column(
                    children: [
                  ...state.sessions.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GcListCard(
                        onTap: () => context.push(GamingRoutes.sessionDetail(s.id)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.status.labelAr, style: gcText(size: 13, weight: FontWeight.w700)),
                                  Text(
                                    '${dateFmt.format(s.startTimeUtc.toLocal())}'
                                    '${s.endTimeUtc == null ? '' : ' → ${dateFmt.format(s.endTimeUtc!.toLocal())}'}',
                                    style: gcText(size: 11, color: GcColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              s.manualPlayCost == null ? '—' : DeviceFormatters.money(s.manualPlayCost!),
                              style: gcText(size: 13.5, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (state.hasMoreSessions)
                    TextButton(
                      onPressed: state.isLoadingMoreSessions
                          ? null
                          : () => ref
                                .read(deviceDetailControllerProvider(device.id).notifier)
                                .loadMoreSessions(),
                      child: Text(state.isLoadingMoreSessions ? 'جار التحميل' : 'عرض المزيد'),
                    ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
