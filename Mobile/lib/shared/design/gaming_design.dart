import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/gaming_routes.dart';
import '../../core/router/app_routes.dart';

/// Visual tokens from the approved `Mobile/design/Gaming_Center_new.html`.
abstract final class GcColors {
  static const bg = Color(0xFF060818);
  static const panel = Color(0xFF111830);
  static const panel2 = Color(0xFF141C3A);
  static const line = Color(0xFF243160);
  static const text = Color(0xFFF5F7FF);
  static const muted = Color(0xFF8D9CC6);
  static const blue = Color(0xFF2FA6FF);
  static const green = Color(0xFF19E3A1);
  static const orange = Color(0xFFFFB24A);
  static const purple = Color(0xFFA25BFF);
  static const pink = Color(0xFFFF4FA3);
  static const cyan = Color(0xFF1BE3F0);

  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF19C4FF), Color(0xFF5B6BFF), Color(0xFFA25BFF)],
  );
}

TextStyle gcText({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color color = GcColors.text,
}) =>
    GoogleFonts.ibmPlexSansArabic(
      fontSize: size,
      fontWeight: weight,
      color: color,
    );

ThemeData gamingCenterTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: GcColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF5B6BFF),
      onPrimary: Colors.white,
      secondary: GcColors.cyan,
      surface: GcColors.panel,
      onSurface: GcColors.text,
      error: Color(0xFFFF5177),
    ),
  );
  return base.copyWith(
    textTheme: GoogleFonts.ibmPlexSansArabicTextTheme(base.textTheme).apply(
      bodyColor: GcColors.text,
      displayColor: GcColors.text,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: const Color(0xF0080B1C),
      foregroundColor: GcColors.text,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: gcText(size: 16, weight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF0A0F26),
      labelStyle: gcText(size: 12, color: const Color(0xFFAEBDE3)),
      hintStyle: gcText(size: 13, color: GcColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFF2A3868)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFF2A3868)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: GcColors.blue),
      ),
    ),
  );
}

class GcBackground extends StatelessWidget {
  const GcBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.7, -0.9),
          radius: 1.2,
          colors: [Color(0x553550C6), GcColors.bg],
        ),
      ),
      child: child,
    );
  }
}

class GcBrandBar extends StatelessWidget {
  const GcBrandBar({super.key, this.trailing});
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: GcColors.brand,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Text('🎮', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gaming Center', style: gcText(size: 15, weight: FontWeight.w700)),
                Text(
                  'نظام إدارة مركز الألعاب',
                  style: gcText(size: 11, color: GcColors.muted),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class GcPeriodSelector extends StatelessWidget {
  const GcPeriodSelector({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1430),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: GcColors.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => onSelected(i),
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        gradient: i == selectedIndex ? GcColors.brand : null,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        style: gcText(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: i == selectedIndex ? Colors.white : GcColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GcMetricCard extends StatelessWidget {
  const GcMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.emoji,
    required this.accent,
  });

  final String label;
  final String value;
  final String emoji;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: GcColors.line),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF141C3C), Color(0xFF0D1330)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 17)),
          ),
          const SizedBox(height: 9),
          Text(label, style: gcText(size: 11.5, color: GcColors.muted)),
          const SizedBox(height: 3),
          Text(value, style: gcText(size: 18, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class GcPrimaryButton extends StatelessWidget {
  const GcPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: GcColors.brand,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: busy ? null : onPressed,
          child: SizedBox(
            height: 48,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(label, style: gcText(size: 14, weight: FontWeight.w700)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Header row used by every top-level tab screen (Devices, Sales,
/// Purchases/Expenses, Reports): title + subtitle + an optional trailing
/// action button, matching the HTML reference's `.row` + `h1`/`.sub` pattern.
class GcHeaderRow extends StatelessWidget {
  const GcHeaderRow({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: gcText(size: 21, weight: FontWeight.w700)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: gcText(size: 12.5, color: GcColors.muted)),
              ],
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

/// Gradient pill button used for header-row actions ("+ إضافة ...").
class GcHeaderButton extends StatelessWidget {
  const GcHeaderButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: GcColors.brand,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              label,
              style: gcText(size: 12.5, weight: FontWeight.w700, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// Search field matching the HTML `.search` input.
class GcSearchField extends StatelessWidget {
  const GcSearchField({super.key, required this.hintText, this.onChanged});

  final String hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: gcText(size: 13.5),
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: const Icon(Icons.search_rounded, color: GcColors.muted),
      ),
    );
  }
}

/// A single filter chip in a `GcChipsRow`.
class GcChipData {
  const GcChipData({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
}

/// Horizontal, wrapping row of pill filter chips matching the HTML `.chip`
/// style — used instead of Material `FilterChip` so narrow phone widths
/// reflow onto a second line instead of clipping (`DEF-17`).
class GcChipsRow extends StatelessWidget {
  const GcChipsRow({super.key, required this.chips});
  final List<GcChipData> chips;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final chip in chips)
          Material(
            color: chip.selected ? null : const Color(0xFF0D1430),
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: chip.onTap,
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: chip.selected ? GcColors.brand : null,
                  border: chip.selected
                      ? null
                      : Border.all(color: GcColors.line),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Text(
                  chip.label,
                  style: gcText(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: chip.selected ? Colors.white : GcColors.muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Small colored status pill matching the HTML `.tag` element.
class GcTag extends StatelessWidget {
  const GcTag({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: gcText(size: 11.5, weight: FontWeight.w700, color: color),
      ),
    );
  }
}

/// Square icon badge matching the HTML `.icon-badge` element.
class GcIconBadge extends StatelessWidget {
  const GcIconBadge({super.key, required this.emoji, required this.color, this.size = 36});
  final String emoji;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(size * 0.33),
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.44)),
    );
  }
}

/// Row-card container matching the HTML `.list-card .table-row` pattern —
/// a bordered panel row, tappable when [onTap] is set.
class GcListCard extends StatelessWidget {
  const GcListCard({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(14),
      child: child,
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GcColors.line),
        color: GcColors.panel,
      ),
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: onTap,
                child: content,
              ),
            ),
    );
  }
}

/// Compact metric panel used in list headers (HTML `.metric`), smaller than
/// `GcMetricCard` and without the leading icon badge required.
class GcMiniMetric extends StatelessWidget {
  const GcMiniMetric({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.accent,
  });

  final String label;
  final String value;
  final GcIconBadge? icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: GcColors.line),
          color: GcColors.panel2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[icon!, const SizedBox(height: 8)],
            Text(label, style: gcText(size: 11, color: GcColors.muted)),
            const SizedBox(height: 3),
            Text(
              value,
              style: gcText(size: 16, weight: FontWeight.w800, color: accent ?? GcColors.text),
            ),
          ],
        ),
      ),
    );
  }
}

/// Five-tab bar matching the approved HTML: home, devices, sales, purchases, reports.
class GcFloatingNav extends StatelessWidget {
  const GcFloatingNav({super.key, required this.index});

  final int index;

  static const _items = [
    (0, 'الرئيسية', '⌂', AppRoutes.home),
    (1, 'الأجهزة', '🎮', GamingRoutes.devices),
    (2, 'المبيعات', '🛒', GamingRoutes.salesHistory),
    (3, 'المشتريات', '🧾', GamingRoutes.purchases),
    (4, 'التقارير', '▥', GamingRoutes.reports),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xEE0C1130),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF2A3868)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              for (final item in _items)
                Expanded(
                  child: InkWell(
                    onTap: item.$1 == index ? null : () => context.go(item.$4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: item.$1 == index ? GcColors.brand : null,
                          ),
                          child: Text(item.$3, style: const TextStyle(fontSize: 16)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.$2,
                          style: gcText(
                            size: 10,
                            weight: FontWeight.w600,
                            color: item.$1 == index
                                ? const Color(0xFFCFE8FF)
                                : const Color(0xFF7A89B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
