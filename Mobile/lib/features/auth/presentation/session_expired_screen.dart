import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/auth_session_controller.dart';
import '../../../core/translations/app_localization.dart';

/// Shown when both access and refresh tokens are expired/revoked (`FR-002`).
class SessionExpiredScreen extends ConsumerWidget {
  const SessionExpiredScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const SessionExpiredScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.tr;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_clock_rounded,
                    size: 64,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.sessionExpiredTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.sessionExpiredMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () async {
                      await ref.read(authSessionProvider.notifier).logout();
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(l10n.loginTitle),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
