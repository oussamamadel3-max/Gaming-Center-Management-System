import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../application/device_providers.dart';

/// Shared create/edit device form (`FR-005`, `FR-006`).
class DeviceFormResult {
  const DeviceFormResult({
    required this.name,
    required this.deviceType,
    required this.indicativeHourlyRate,
    required this.status,
  });

  final String name;
  final DeviceType deviceType;
  final double indicativeHourlyRate;
  final DeviceStatus status;
}

Future<DeviceFormResult?> showDeviceFormSheet(
  BuildContext context, {
  required String title,
  DeviceDto? initial,
  bool allowStatus = true,
  String? errorText,
}) {
  return showModalBottomSheet<DeviceFormResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: _DeviceFormBody(
          title: title,
          initial: initial,
          allowStatus: allowStatus,
          externalError: errorText,
        ),
      );
    },
  );
}

class _DeviceFormBody extends StatefulWidget {
  const _DeviceFormBody({
    required this.title,
    this.initial,
    required this.allowStatus,
    this.externalError,
  });

  final String title;
  final DeviceDto? initial;
  final bool allowStatus;
  final String? externalError;

  @override
  State<_DeviceFormBody> createState() => _DeviceFormBodyState();
}

class _DeviceFormBodyState extends State<_DeviceFormBody> {
  late final TextEditingController _name;
  late final TextEditingController _rate;
  late DeviceType _type;
  late DeviceStatus _status;
  String? _nameError;
  String? _rateError;

  @override
  void initState() {
    super.initState();
    final d = widget.initial;
    _name = TextEditingController(text: d?.name ?? '');
    _rate = TextEditingController(
      text: d == null ? '' : d.indicativeHourlyRate.toStringAsFixed(2),
    );
    _type = d?.deviceType ?? DeviceType.playStation;
    _status = d == null
        ? DeviceStatus.available
        : (d.status == DeviceStatus.busy
              ? DeviceStatus.available
              : d.status);
  }

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final rate = double.tryParse(_rate.text.trim().replaceAll(',', ''));
    setState(() {
      _nameError = name.isEmpty ? 'هذا الحقل إلزامي' : null;
      _rateError = rate == null
          ? 'أدخل سعراً صالحاً'
          : (rate < 0 ? 'السعر لا يمكن أن يكون سالباً' : null);
    });
    if (_nameError != null || _rateError != null) return;

    Navigator.of(context).pop(
      DeviceFormResult(
        name: name,
        deviceType: _type,
        indicativeHourlyRate: rate!,
        status: _status,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'اسم / رقم الجهاز',
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<DeviceType>(
            key: ValueKey(_type),
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'النوع'),
            items: DeviceType.values
                .map(
                  (t) => DropdownMenuItem(value: t, child: Text(t.labelAr)),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _type = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _rate,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: InputDecoration(
              labelText: 'سعر الساعة الاسترشادي (USD)',
              prefixText: '\$ ',
              errorText: _rateError,
            ),
          ),
          if (widget.allowStatus) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<DeviceStatus>(
              key: ValueKey(_status),
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'الحالة الابتدائية'),
              items: DeviceStatus.manualSelectable
                  .map(
                    (s) =>
                        DropdownMenuItem(value: s, child: Text(s.labelAr)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _status = v);
              },
            ),
          ],
          if (widget.externalError != null) ...[
            const SizedBox(height: 8),
            Text(
              widget.externalError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}
