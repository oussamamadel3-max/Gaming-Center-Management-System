import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/theme_provider.dart';
import '../translations/src/localization_extension.dart';

class ThemeDialog {
  static void show(BuildContext context, WidgetRef ref, ThemeMode currentMode) {
    final colorScheme = Theme.of(context).colorScheme;
    final tr = context.tr;
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(tr.theme),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _tile(
                context: context,
                ref: ref,
                dialogContext: dialogContext,
                mode: ThemeMode.system,
                current: currentMode,
                title: tr.system,
                icon: Icons.brightness_auto_rounded,
              ),
              _tile(
                context: context,
                ref: ref,
                dialogContext: dialogContext,
                mode: ThemeMode.light,
                current: currentMode,
                title: tr.light,
                icon: Icons.light_mode_rounded,
              ),
              _tile(
                context: context,
                ref: ref,
                dialogContext: dialogContext,
                mode: ThemeMode.dark,
                current: currentMode,
                title: tr.dark,
                icon: Icons.dark_mode_rounded,
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _tile({
    required BuildContext context,
    required WidgetRef ref,
    required BuildContext dialogContext,
    required ThemeMode mode,
    required ThemeMode current,
    required String title,
    required IconData icon,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final tr = context.tr;
    final colorScheme = Theme.of(context).colorScheme;
    final selected = mode == current;

    return ListTile(
      leading: Icon(
        selected ? Icons.check_circle : icon,
        color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
      ),
      title: Text(
        title,
        style: textTheme.labelSmall?.copyWith(
          color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      onTap: () {
        ref.read(themeModeProvider.notifier).setTheme(mode);
        Navigator.pop(dialogContext);
      },
    );
  }
}
