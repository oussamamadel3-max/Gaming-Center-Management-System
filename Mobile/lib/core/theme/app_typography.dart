import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// 🔤 Typography System
/// Colors come from [AppColors] so a palette swap restyles all text.
abstract class AppTypography {
  static String get displayFont => GoogleFonts.syne().fontFamily!;
  static String get bodyFont => GoogleFonts.dmSans().fontFamily!;

  static TextTheme lightTextTheme = _textTheme(
    display: AppColors.lightOnBackground,
    body: AppColors.lightOnSurface,
    muted: AppColors.lightSubtext,
    faint: AppColors.lightDisabled,
  );

  static TextTheme darkTextTheme = _textTheme(
    display: AppColors.darkOnBackground,
    body: AppColors.darkOnSurface,
    muted: AppColors.darkSubtext,
    faint: AppColors.darkDisabled,
  );

  static TextTheme _textTheme({
    required Color display,
    required Color body,
    required Color muted,
    required Color faint,
  }) {
    return TextTheme(
      displayLarge: GoogleFonts.syne(
        fontSize: 57,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.5,
        color: display,
      ),
      displayMedium: GoogleFonts.syne(
        fontSize: 45,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.0,
        color: display,
      ),
      displaySmall: GoogleFonts.syne(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: display,
      ),
      headlineLarge: GoogleFonts.syne(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: display,
      ),
      headlineMedium: GoogleFonts.syne(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: display,
      ),
      headlineSmall: GoogleFonts.syne(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: display,
      ),
      titleLarge: GoogleFonts.syne(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: display,
      ),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.15,
        color: display,
      ),
      titleSmall: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: display,
      ),
      bodyLarge: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.5,
        color: body,
      ),
      bodyMedium: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.25,
        color: body,
      ),
      bodySmall: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.4,
        color: muted,
      ),
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: display,
      ),
      labelMedium: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        color: muted,
      ),
      labelSmall: GoogleFonts.dmSans(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        color: faint,
      ),
    );
  }
}
