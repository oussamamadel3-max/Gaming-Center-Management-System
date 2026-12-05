import 'package:app_core/shared/gaming_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/design/gaming_design.dart';
import '../application/sale_providers.dart';
import 'sale_form_controller.dart';

/// Create sale (`FR-015`/`FR-014`, multi-item form with suggestions).
///
/// [initialSessionId], when given, pre-links the new sale to that active
/// session (`BR-008`) — entered via the session-active screen's "＋ إضافة
/// بيع لهذه الجلسة" shortcut (SRS `FR-014` step 1: "يفتح المالك الجلسة
/// النشطة ... ويضيف مادة"). It is applied once `SaleFormController`'s
/// bootstrap (which loads `activeSessions`) has finished, so the dropdown's
/// `initialValue` always matches one of its `items`.
class SaleFormScreen extends ConsumerStatefulWidget {
  const SaleFormScreen({super.key, this.initialSessionId});

  final String? initialSessionId;

  static Widget builder(BuildContext context, GoRouterState state) =>
      SaleFormScreen(initialSessionId: state.uri.queryParameters['sessionId']);

  @override
  ConsumerState<SaleFormScreen> createState() => _SaleFormScreenState();
}

class _SaleFormScreenState extends ConsumerState<SaleFormScreen> {
  final _lineKeys = <int, GlobalKey<FormFieldState<String>>>{};
  bool _appliedInitialSession = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(saleFormControllerProvider);
    final controller = ref.read(saleFormControllerProvider.notifier);

    if (!_appliedInitialSession &&
        !state.isBootstrapping &&
        widget.initialSessionId != null) {
      _appliedInitialSession = true;
      final exists = state.activeSessions
          .any((s) => s.sessionId == widget.initialSessionId);
      if (exists) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => controller.setGamingSession(widget.initialSessionId),
        );
      }
    }

    return Scaffold(
      backgroundColor: GcColors.bg,
      bottomNavigationBar: SafeArea(
        child: Container(
          color: GcColors.bg,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: GcPrimaryButton(
            label: 'حفظ · ${GamingFormatters.money(state.runningTotal)}',
            busy: state.isSaving,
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
          ),
        ),
      ),
      body: GcBackground(
        child: SafeArea(
          child: state.isBootstrapping
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    const GcHeaderRow(title: 'بيع جديد'),
                    const SizedBox(height: 14),
                    Text(
                      'ربط بجلسة نشطة (اختياري)',
                      style: gcText(size: 13.5, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String?>(
                      key: ValueKey(state.gamingSessionId),
                      decoration: _fieldDecoration(
                        labelText: 'الجلسة',
                        hintText: 'بيع مستقل',
                      ),
                      style: gcText(size: 13.5),
                      dropdownColor: GcColors.panel,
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
                            style: gcText(size: 13.5, weight: FontWeight.w700),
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
                        style: gcText(size: 12.5, color: const Color(0xFFFF5177)),
                      ),
                      const SizedBox(height: 8),
                    ],
                    ...List.generate(state.lines.length, (index) {
                      _lineKeys.putIfAbsent(
                        index,
                        () => GlobalKey<FormFieldState<String>>(),
                      );
                      final line = state.lines[index];
                      final suggestions =
                          state.suggestionsByLine[index] ?? const [];
                      final lineError = state.lineErrors[index];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                        decoration: BoxDecoration(
                          color: GcColors.panel,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: GcColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'سطر ${index + 1}',
                                  style: gcText(size: 13, weight: FontWeight.w700),
                                ),
                                const Spacer(),
                                if (state.lines.length > 1)
                                  IconButton(
                                    tooltip: 'حذف السطر',
                                    onPressed: () => controller.removeLine(index),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: GcColors.muted,
                                    ),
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
                                  (s) => s.itemName.toLowerCase().contains(q),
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
                                  style: gcText(size: 13.5),
                                  decoration: _fieldDecoration(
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
                                    color: GcColors.panel2,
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
                                            title: Text(
                                              opt.itemName,
                                              style: gcText(size: 13),
                                            ),
                                            subtitle: Text(
                                              opt.category.labelAr,
                                              style: gcText(
                                                size: 11,
                                                color: GcColors.muted,
                                              ),
                                            ),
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
                              decoration: _fieldDecoration(labelText: 'التصنيف'),
                              style: gcText(size: 13.5),
                              dropdownColor: GcColors.panel,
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
                                    style: gcText(size: 13.5),
                                    decoration: _fieldDecoration(labelText: 'الكمية'),
                                    keyboardType: TextInputType.number,
                                    initialValue: '${line.quantity}',
                                    onChanged: (v) =>
                                        controller.updateLineQuantity(index, v),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    style: gcText(size: 13.5),
                                    decoration: _fieldDecoration(
                                      labelText: 'سعر الوحدة (\$)',
                                    ),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    initialValue: line.unitPrice == 0
                                        ? ''
                                        : '${line.unitPrice}',
                                    onChanged: (v) => controller
                                        .updateLineUnitPrice(index, v),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                'المجموع: ${GamingFormatters.money(line.lineTotal)}',
                                style: gcText(size: 12.5, weight: FontWeight.w700, color: GcColors.blue),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(color: GcColors.line),
                    Text(
                      'الإجمالي: ${GamingFormatters.money(state.runningTotal)}',
                      textAlign: TextAlign.end,
                      style: gcText(size: 16, weight: FontWeight.w800),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    String? hintText,
    String? errorText,
  }) =>
      InputDecoration(
        labelText: labelText,
        hintText: hintText,
        errorText: errorText,
        labelStyle: gcText(size: 12.5, color: GcColors.muted),
        hintStyle: gcText(size: 12.5, color: GcColors.muted),
        filled: true,
        fillColor: GcColors.panel2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: GcColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: GcColors.line),
        ),
      );
}
