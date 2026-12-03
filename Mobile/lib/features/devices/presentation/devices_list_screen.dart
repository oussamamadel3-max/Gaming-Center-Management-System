import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/widgets/my_empty_state.dart';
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
      appBar: AppBar(
        title: const Text('الأجهزة'),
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
        onPressed: () => _addDevice(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('إضافة جهاز'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  onChanged: controller.setSearch,
                  onSubmitted: (_) => controller.applySearch(),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'بحث بالاسم / الرقم',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      onPressed: controller.applySearch,
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('الكل'),
                        selected:
                            state.statusFilter == null &&
                            state.typeFilter == null,
                        onSelected: (_) => controller.clearFilters(),
                      ),
                      const SizedBox(width: 8),
                      ...DeviceStatus.values.map(
                        (s) => Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: FilterChip(
                            label: Text(s.labelAr),
                            selected: state.statusFilter == s,
                            onSelected: (selected) => controller
                                .setStatusFilter(selected ? s : null),
                          ),
                        ),
                      ),
                      ...DeviceType.values.map(
                        (t) => Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: FilterChip(
                            label: Text(t.labelAr),
                            selected: state.typeFilter == t,
                            onSelected: (selected) =>
                                controller.setTypeFilter(selected ? t : null),
                          ),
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
        size: MyEmptySize.lg,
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
          size: MyEmptySize.lg,
        );
      }
      return MyEmptyState(
        type: MyEmptyType.empty,
        title: 'لا توجد أجهزة مضافة بعد',
        subtitle: 'أضف جهازك الأول لبدء إدارة الجلسات',
        primaryActionLabel: 'إضافة جهاز',
        onPrimaryAction: onAdd,
        size: MyEmptySize.lg,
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
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  device.deviceType == DeviceType.pc
                      ? Icons.computer_rounded
                      : Icons.sports_esports_rounded,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${device.deviceType.labelAr} · ${DeviceFormatters.money(device.indicativeHourlyRate)}/ساعة',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (device.status == DeviceStatus.busy && active != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: Colors.orange.shade800,
                          ),
                          const SizedBox(width: 4),
                          ElapsedTimerText(session: active!),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              DeviceStatusChip(status: device.status),
            ],
          ),
        ),
      ),
    );
  }
}
