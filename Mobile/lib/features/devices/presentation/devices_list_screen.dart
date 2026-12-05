import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/design/gaming_design.dart';
import '../application/device_providers.dart';
import 'device_formatters.dart';
import 'devices_list_controller.dart';
import 'widgets/device_form_sheet.dart';
import 'widgets/device_status_chip.dart';
import 'widgets/elapsed_timer_text.dart';

/// Devices list (`FR-004`–`FR-005`, SRS §10.1.2 "الأجهزة").
class DevicesListScreen extends ConsumerWidget {
  const DevicesListScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const DevicesListScreen();

  Future<void> _addDevice(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(devicesListControllerProvider.notifier);
    final form = await showDeviceFormSheet(
      context,
      title: 'إضافة جهاز',
      allowStatus: true,
    );
    if (form == null || !context.mounted) return;

    final ok = await controller.createDevice(
      name: form.name,
      type: form.deviceType,
      hourlyRate: form.indicativeHourlyRate,
      status: form.status,
      requiredFieldMessage: 'هذا الحقل إلزامي',
      invalidRateMessage: 'السعر لا يمكن أن يكون سالباً',
    );
    if (!ok && context.mounted) {
      final err = ref.read(devicesListControllerProvider).actionError;
      if (err != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(devicesListControllerProvider);
    final controller = ref.read(devicesListControllerProvider.notifier);

    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: const GcFloatingNav(index: 1),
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
                      title: 'الأجهزة',
                      subtitle: 'إدارة أجهزة PlayStation و PC',
                      action: GcHeaderButton(
                        label: '＋ إضافة جهاز',
                        onPressed: () => _addDevice(context, ref),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GcSearchField(
                      hintText: '⌕ ابحث باسم الجهاز...',
                      onChanged: controller.setSearch,
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: GcChipsRow(
                        chips: [
                          GcChipData(
                            label: 'الكل · ${state.devices.length}',
                            selected: state.statusFilter == null && state.typeFilter == null,
                            onTap: controller.clearFilters,
                          ),
                          for (final s in DeviceStatus.values)
                            GcChipData(
                              label: s.labelAr,
                              selected: state.statusFilter == s,
                              onTap: () => controller.setStatusFilter(
                                state.statusFilter == s ? null : s,
                              ),
                            ),
                          for (final t in DeviceType.values)
                            GcChipData(
                              label: t.labelAr,
                              selected: state.typeFilter == t,
                              onTap: () => controller.setTypeFilter(
                                state.typeFilter == t ? null : t,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _DevicesBody(
                  state: state,
                  onRetry: () => controller.load(),
                  onRefresh: () => controller.load(refresh: true),
                  onClearFilters: controller.clearFilters,
                  onAdd: () => _addDevice(context, ref),
                  onOpen: (id) => context.push(GamingRoutes.deviceDetail(id)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DevicesBody extends StatelessWidget {
  const _DevicesBody({
    required this.state,
    required this.onRetry,
    required this.onRefresh,
    required this.onClearFilters,
    required this.onAdd,
    required this.onOpen,
  });

  final DevicesListUiState state;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback onClearFilters;
  final VoidCallback onAdd;
  final void Function(String id) onOpen;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.devices.isEmpty) {
      return MyEmptyState.error(
        subtitle: state.errorMessage!,
        onRetry: onRetry,
        size: MyEmptySize.md,
      );
    }

    if (state.devices.isEmpty) {
      if (state.hasActiveFilters) {
        return MyEmptyState(
          type: MyEmptyType.search,
          title: 'لا توجد أجهزة مطابقة',
          subtitle: 'جرّب تغيير البحث أو عوامل التصفية',
          primaryActionLabel: 'مسح التصفية',
          onPrimaryAction: onClearFilters,
          size: MyEmptySize.md,
        );
      }
      return MyEmptyState(
        type: MyEmptyType.empty,
        title: 'لا توجد أجهزة مضافة بعد',
        subtitle: 'أضف جهازك الأول لبدء إدارة الجلسات',
        primaryActionLabel: 'إضافة جهاز',
        onPrimaryAction: onAdd,
        size: MyEmptySize.md,
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        itemCount: state.devices.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final device = state.devices[index];
          final active = state.activeByDeviceId[device.id];
          return _DeviceTile(
            device: device,
            active: active,
            onTap: () => onOpen(device.id),
          );
        },
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.active,
    required this.onTap,
  });

  final DeviceDto device;
  final ActiveSessionDto? active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GcListCard(
      onTap: onTap,
      child: Row(
        children: [
          GcIconBadge(
            emoji: device.deviceType == DeviceType.pc ? '🖥️' : '🎮',
            color: GcColors.blue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.name, style: gcText(size: 14.5, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  '${device.deviceType.labelAr} · سعر الساعة الاسترشادي',
                  style: gcText(size: 11.5, color: GcColors.muted),
                ),
                Text(
                  '${DeviceFormatters.money(device.indicativeHourlyRate)} / ساعة',
                  style: gcText(size: 12.5, weight: FontWeight.w600, color: GcColors.blue),
                ),
                if (device.status == DeviceStatus.busy && active != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 14, color: GcColors.orange),
                      const SizedBox(width: 4),
                      ElapsedTimerText(session: active!),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          DeviceStatusChip(status: device.status),
          const Icon(Icons.chevron_left_rounded, color: GcColors.muted),
        ],
      ),
    );
  }
}
