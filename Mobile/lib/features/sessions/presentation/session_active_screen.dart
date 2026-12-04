import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/gaming_routes.dart';
import '../../../core/widgets/my_empty_state.dart';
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
    final theme = Theme.of(context);
    final active = state.activeSession;

    if (state.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('جلسة اللعب')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('جلسة اللعب')),
        body: MyEmptyState.error(
          subtitle: state.errorMessage!,
          onRetry: () => ref
              .read(sessionActiveControllerProvider(widget.deviceId).notifier)
              .load(),
          size: MyEmptySize.lg,
        ),
      );
    }

    final title = active?.deviceName.isNotEmpty == true
        ? active!.deviceName
        : 'جلسة اللعب';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(sessionActiveControllerProvider(widget.deviceId).notifier)
            .load(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            if (state.hasActiveSession && active != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'جلسة نشطة',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        active.deviceType.labelAr,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'الوقت المنقضي',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Center(child: SessionElapsedTimer(session: active)),
                      const SizedBox(height: 12),
                      Text(
                        'سعر الساعة الاسترشادي: ${SessionFormatters.money(active.indicativeHourlyRate)} / ساعة',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'إنهاء الجلسة',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                // Manual, never formula-driven, pricing (`BR-006`) — the
                // rule ID itself must never appear in user-facing copy
                // (`DEF-18`).
                'أدخل تكلفة اللعب النهائية (USD) — إدخال يدوي.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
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
                decoration: const InputDecoration(
                  labelText: 'تكلفة اللعب',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: state.isEnding ? null : _end,
                icon: state.isEnding
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.stop_circle_outlined),
                label: const Text('إنهاء الجلسة'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ] else ...[
              const MyEmptyState(
                type: MyEmptyType.empty,
                title: 'لا توجد جلسة نشطة',
                subtitle: 'ابدأ جلسة لعب على هذا الجهاز',
                size: MyEmptySize.md,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: state.isStarting ? null : _start,
                icon: state.isStarting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow_rounded),
                label: const Text('بدء الجلسة'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}