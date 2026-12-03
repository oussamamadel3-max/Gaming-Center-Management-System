import 'package:flutter/material.dart';

import '../../application/device_providers.dart';

/// Color + text status indicator (`FR-004`, `TASK-028` live status distinction).
class DeviceStatusChip extends StatelessWidget {
  const DeviceStatusChip({super.key, required this.status});

  final DeviceStatus status;

  Color _color(ColorScheme scheme) => switch (status) {
    DeviceStatus.available => Colors.green.shade700,
    DeviceStatus.busy => Colors.orange.shade800,
    DeviceStatus.maintenance => Colors.blueGrey.shade600,
    DeviceStatus.disabled => scheme.error,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = _color(scheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        status.labelAr,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
