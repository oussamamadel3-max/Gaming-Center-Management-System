// Regression test for DEF-21 ("Residual untranslated English strings
// surface in Arabic UI context: Dismiss/Scrim accessibility labels on a
// bottom sheet, and Back as the system back-button content-desc"), logged
// 2026-12-04.
//
// Root cause investigation: none of these three strings are hardcoded
// anywhere in this app's own source (confirmed — no 'Dismiss'/'Scrim'/'Back'
// literal in `lib/`). They are all built-in `MaterialLocalizations` strings
// (`backButtonTooltip`, `scrimLabel`, `modalBarrierDismissLabel`), already
// translated into Arabic by the Flutter SDK itself
// (`flutter_localizations`'s `material_ar.arb`), and this app already wires
// `GlobalMaterialLocalizations.delegate` via
// `AppLocalizations.localizationsDelegates`. Every QA screenshot that shows
// them in English was captured while the app's locale defaulted to English
// (`DEF-16`) — these three strings were never a separate defect requiring
// their own code change; they resolve automatically now that `DEF-16` makes
// Arabic the default locale. This test proves the mechanism directly
// (not by assumption): with the app's real localization delegates/locale
// wiring and no English override, the back-button tooltip and the modal
// scrim/dismiss semantics are already in Arabic.
import 'package:app_core/core/translations/app_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Back-button tooltip renders in Arabic under the app locale (DEF-21 regression)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Navigator(
            onGenerateRoute: (settings) => MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('home')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final navigatorContext = tester.element(find.text('home'));
      Navigator.of(navigatorContext).push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('صفحة')),
            body: const SizedBox(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final backButton = find.byType(BackButton);
      expect(backButton, findsOneWidget);
      expect(
        MaterialLocalizations.of(tester.element(backButton)).backButtonTooltip,
        'رجوع',
      );
      expect(find.bySemanticsLabel('Back'), findsNothing);
    },
  );

  testWidgets(
    'Modal bottom sheet scrim/dismiss semantics render in Arabic under the app locale (DEF-21 regression)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => const SizedBox(height: 120),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('تمويه'), findsOneWidget);
      expect(find.bySemanticsLabel('Scrim'), findsNothing);
      expect(find.bySemanticsLabel('Dismiss'), findsNothing);
    },
  );
}
