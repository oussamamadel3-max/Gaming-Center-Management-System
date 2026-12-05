import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/design/gaming_design.dart';
import '../application/session_providers.dart';
import 'session_active_controller.dart';
import 'session_formatters.dart';
import 'widgets/session_elapsed_timer.dart';

/// بدء/إنهاء جلسة لجهاز (`SRS §10.1.2` — `/home/devices/:deviceId/session`).
class SessionActiveScreen extends ConsumerStatefulWidget {
  const SessionActiveScreen({super.key, required this.deviceId});

  final String deviceId;

  static Widget builder(BuildContext context, GoRouterState state) {
    final deviceId = state.pathParameters['deviceId'] ?? '';
    return SessionActiveScreen(deviceId: deviceId);
  }

  @override
  ConsumerState<SessionActiveScreen> createState() => _SessionActiveScreenState();
}

class _SessionActiveScreenState extends ConsumerState<SessionActiveScreen> {
  final _costController = TextEditingController();
  final _costFocus = FocusNode();

  @override
  void dispose() {
    _costController.dispose();
    _costFocus.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final ok = await ref
        .read(sessionActiveControllerProvider(widget.deviceId).notifier)
        .startSession();
    if (!ok && mounted) {
      final err =
          ref.read(sessionActiveControllerProvider(widget.deviceId)).actionError;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  Future<void> _end() async {
    final raw = _costController.text.trim();
    final cost = double.tryParse(raw);
    if (cost == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل تكلفة لعب صالحة بالدولار.')),
      );
      return;
    }

    final sessionId = await ref
        .read(sessionActiveControllerProvider(widget.deviceId).notifier)
        .endSession(cost);
    if (sessionId != null && mounted) {
      context.go(GamingRoutes.sessionDetail(sessionId));
      return;
    }
    if (mounted) {
      final err =
          ref.read(sessionActiveControllerProvider(widget.deviceId)).actionError;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionActiveControllerProvider(widget.deviceId));
    final active = state.activeSession;

    if (state.isLoading) {
      return Scaffold(
        backgroundColor: GcColors.bg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null) {
      return Scaffold(
        backgroundColor: GcColors.bg,
        body: GcBackground(
          child: SafeArea(
            child: MyEmptyState.error(
              subtitle: state.errorMessage!,
              onRetry: () => ref
                  .read(sessionActiveControllerProvider(widget.deviceId).notifier)
                  .load(),
              size: MyEmptySize.lg,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: GcColors.bg,
      body: GcBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () => ref
                .read(sessionActiveControllerProvider(widget.deviceId).notifier)
                .load(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                TextButton.icon(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('رجوع للجهاز'),
                ),
                if (state.hasActiveSession && active != null) ...[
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
                          emoji: active.deviceType == DeviceType.pc ? '🖥️' : '🎮',
                          color: GcColors.orange,
                          size: 56,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          active.deviceName.isNotEmpty ? active.deviceName : 'جلسة اللعب',
                          style: gcText(size: 20, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(active.deviceType.labelAr, style: gcText(size: 12.5, color: GcColors.muted)),
                        const SizedBox(height: 14),
                        SessionElapsedTimer(session: active),
                        const SizedBox(height: 4),
                        Text('الوقت المنقضي', style: gcText(size: 11, color: GcColors.muted)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      GcMiniMetric(
                        label: 'سعر الساعة الاسترشادي',
                        value: '${SessionFormatters.money(active.indicativeHourlyRate)} / ساعة',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      GamingRoutes.saleNewForSession(active.sessionId),
                    ),
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text('إضافة بيع لهذه الجلسة'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text('إنهاء الجلسة', style: gcText(size: 16, weight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    // Manual, never formula-driven, pricing (`BR-006`) — the
                    // rule ID itself must never appear in user-facing copy
                    // (`DEF-18`).
                    'أدخل تكلفة اللعب النهائية (USD) — إدخال يدوي.',
                    style: gcText(size: 12, color: GcColors.muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'سيُجمع تلقائياً مع أي مبيعات مرتبطة بهذه الجلسة عند عرض تفاصيلها.',
                    style: gcText(size: 11, color: GcColors.muted),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _costController,
                    focusNode: _costFocus,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    style: gcText(size: 14),
                    decoration: InputDecoration(
                      labelText: 'تكلفة اللعب',
                      labelStyle: gcText(size: 13, color: GcColors.muted),
                      prefixText: '\$ ',
                      prefixStyle: gcText(size: 14),
                      filled: true,
                      fillColor: GcColors.panel2,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: GcColors.line),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  state.isEnding
                      ? const Center(child: CircularProgressIndicator())
                      : GcPrimaryButton(
                          label: '⏹ إنهاء الجلسة وإدخال التكلفة',
                          onPressed: _end,
                        ),
                ] else ...[
                  const MyEmptyState(
                    type: MyEmptyType.empty,
                    title: 'لا توجد جلسة نشطة',
                    subtitle: 'ابدأ جلسة لعب على هذا الجهاز',
                    size: MyEmptySize.md,
                  ),
                  const SizedBox(height: 24),
                  state.isStarting
                      ? const Center(child: CircularProgressIndicator())
                      : GcPrimaryButton(
                          label: '▶ بدء الجلسة',
                          onPressed: _start,
                        ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}