import 'package:app_core/shared/gaming_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application/sale_providers.dart';
import 'sale_form_controller.dart';

/// Create sale (`FR-015`, multi-item form with suggestions).
class SaleFormScreen extends ConsumerStatefulWidget {
  const SaleFormScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const SaleFormScreen();

  @override
  ConsumerState<SaleFormScreen> createState() => _SaleFormScreenState();
}

class _SaleFormScreenState extends ConsumerState<SaleFormScreen> {
  final _lineKeys = <int, GlobalKey<FormFieldState<String>>>{};

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(saleFormControllerProvider);
    final controller = ref.read(saleFormControllerProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('بيع جديد')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: state.isSaving
                ? null
                : () async {
                    final ok = await controller.submit();
                    if (!context.mounted) return;
                    if (ok) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم تسجيل البيع.')),
                      );
                      context.pop();
                    } else {
                      final err =
                          ref.read(saleFormControllerProvider).submitError;
                      if (err != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(err)),
                        );
                      }
                    }
                  },
            icon: state.isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_rounded),
            label: Text(
              'حفظ · ${GamingFormatters.money(state.runningTotal)}',
            ),
          ),
        ),
      ),
      body: state.isBootstrapping
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Text(
                  'ربط بجلسة نشطة (اختياري)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  key: ValueKey(state.gamingSessionId),
                  decoration: const InputDecoration(
                    labelText: 'الجلسة',
                    hintText: 'بيع مستقل',
                  ),
                  initialValue: state.gamingSessionId,
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('بيع مستقل'),
                    ),
                    ...state.activeSessions.map(
                      (s) => DropdownMenuItem<String?>(
                        value: s.sessionId,
                        child: Text(s.deviceName),
                      ),
                    ),
                  ],
                  onChanged: controller.setGamingSession,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'عناصر البيع',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: controller.addLine,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('إضافة سطر'),
                    ),
                  ],
                ),
                if (state.formError != null) ...[
                  Text(
                    state.formError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  const SizedBox(height: 8),
                ],
                ...List.generate(state.lines.length, (index) {
                  _lineKeys.putIfAbsent(
                    index,
                    () => GlobalKey<FormFieldState<String>>(),
                  );
                  final line = state.lines[index];
                  final suggestions = state.suggestionsByLine[index] ?? const [];
                  final lineError = state.lineErrors[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(
                                'سطر ${index + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              if (state.lines.length > 1)
                                IconButton(
                                  tooltip: 'حذف السطر',
                                  onPressed: () => controller.removeLine(index),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                            ],
                          ),
                          Autocomplete<ItemSuggestionDto>(
                            initialValue: TextEditingValue(text: line.itemName),
                            displayStringForOption: (o) => o.itemName,
                            optionsBuilder: (text) {
                              if (suggestions.isEmpty) return const [];
                              final q = text.text.trim().toLowerCase();
                              if (q.isEmpty) return suggestions;
                              return suggestions.where(
                                (s) =>
                                    s.itemName.toLowerCase().contains(q),
                              );
                            },
                            onSelected: (s) =>
                                controller.applySuggestion(index, s),
                            fieldViewBuilder:
                                (context, fieldCtrl, focusNode, onSubmit) {
                              if (fieldCtrl.text != line.itemName) {
                                fieldCtrl.text = line.itemName;
                                fieldCtrl.selection = TextSelection.collapsed(
                                  offset: line.itemName.length,
                                );
                              }
                              return TextFormField(
                                key: _lineKeys[index],
                                controller: fieldCtrl,
                                focusNode: focusNode,
                                decoration: InputDecoration(
                                  labelText: 'اسم المادة',
                                  errorText: lineError,
                                ),
                                onChanged: (v) =>
                                    controller.updateLineName(index, v),
                              );
                            },
                            optionsViewBuilder: (context, onSelected, options) {
                              if (options.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Align(
                                alignment: Alignment.topCenter,
                                child: Material(
                                  elevation: 4,
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxHeight: 200),
                                    child: ListView.builder(
                                      padding: EdgeInsets.zero,
                                      shrinkWrap: true,
                                      itemCount: options.length,
                                      itemBuilder: (context, i) {
                                        final opt = options.elementAt(i);
                                        return ListTile(
                                          dense: true,
                                          title: Text(opt.itemName),
                                          subtitle: Text(opt.category.labelAr),
                                          onTap: () => onSelected(opt),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<SaleItemCategory>(
                            key: ValueKey('${index}_${line.category}'),
                            decoration: const InputDecoration(
                              labelText: 'التصنيف',
                            ),
                            initialValue: line.category,
                            items: SaleItemCategory.values
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c.labelAr),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                controller.updateLineCategory(index, v);
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  decoration: const InputDecoration(
                                    labelText: 'الكمية',
                                  ),
                                  keyboardType: TextInputType.number,
                                  initialValue: '${line.quantity}',
                                  onChanged: (v) =>
                                      controller.updateLineQuantity(index, v),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  decoration: const InputDecoration(
                                    labelText: 'سعر الوحدة (\$)',
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  initialValue: line.unitPrice == 0
                                      ? ''
                                      : '${line.unitPrice}',
                                  onChanged: (v) =>
                                      controller.updateLineUnitPrice(index, v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              'المجموع: ${GamingFormatters.money(line.lineTotal)}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const Divider(),
                Text(
                  'الإجمالي: ${GamingFormatters.money(state.runningTotal)}',
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
    );
  }
}