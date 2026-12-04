// Regression test for DEF-16 ("Mobile app defaults to English/LTR on first
// launch despite being an Arabic-market product"), logged 2026-12-04.
//
// Root cause: `kDefaultLocale` in
// `lib/core/constants/locale_constants.dart` was `Locale('en')`.
// `LocaleNotifier.build()` returns that constant whenever no locale
// preference has been saved yet (i.e. first launch), so the whole app
// (including `Directionality`, which `MaterialApp` derives from the active
// locale) started in English/LTR. Fixed by changing the default to
// `Locale('ar')`.
import 'package:app_core/core/translations/app_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'First launch (no saved locale preference) defaults to Arabic (DEF-16 regression)',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final locale = container.read(localeProvider);

      expect(
        locale,
        const Locale('ar'),
        reason:
            'DEF-16: a fresh install with no saved locale preference must '
            'default to Arabic (the market this product ships for), not '
            'kDefaultLocale\'s old English default.',
      );
    },
  );

  test('kDefaultLocale constant is Arabic', () {
    expect(kDefaultLocale, const Locale('ar'));
  });
}
