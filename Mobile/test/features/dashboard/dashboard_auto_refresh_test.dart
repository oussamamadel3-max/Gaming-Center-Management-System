// Regression test for DEF-19 ("Mobile Dashboard does not auto-refresh after
// a financial operation (session end, sale, purchase, expense) completes on
// another screen; stale figures persist until the user presses the manual
// refresh control"), logged 2026-12-04.
//
// Root cause: Devices/Sales/Ledger/Reports are reached from the Dashboard
// via `context.push(...)` (see `DashboardScreen`'s bottom `NavigationBar`),
// which keeps the Dashboard's widget/State mounted underneath the pushed
// route rather than disposing it — so `dashboardControllerProvider` (a
// plain, non-family `NotifierProvider`) is never rebuilt, and nothing ever
// reloads it, when the user does a financial operation on the pushed
// screen and pops back. Fixed by subscribing `DashboardScreen` to a shared
// `RouteObserver` (`appRouteObserver`, wired into `GoRouter`'s
// `observers:`) and reloading in `RouteAware.didPopNext()`, which Flutter
// calls exactly when a route pushed on top of this one is popped and this
// one becomes visible again.
import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/core/router/app_router.dart';
import 'package:app_core/features/dashboard/application/dashboard_providers.dart';
import 'package:app_core/features/dashboard/data/dashboard_repository.dart';
import 'package:app_core/features/dashboard/presentation/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDashboardRepository implements DashboardRepository {
  _FakeDashboardRepository(this.netProfit);
  double netProfit;

  @override
  Future<Result<DashboardDto>> getDashboard(DashboardQuery query) async {
    return Success(
      DashboardDto(
        serverUtcNow: DateTime.utc(2026, 12, 4, 12),
        fromUtc: DateTime.utc(2026, 12, 4),
        toUtc: DateTime.utc(2026, 12, 4, 12),
        availableDevices: 4,
        busyDevices: 1,
        maintenanceDevices: 0,
        disabledDevices: 0,
        activeSessions: 1,
        completedSessionsCount: 2,
        salesCount: 3,
        playRevenue: 20,
        salesRevenue: 15,
        purchases: 5,
        operationalExpenses: 2,
        totalRevenue: 35,
        totalExpenses: 7,
        netProfit: netProfit,
      ),
    );
  }
}

void main() {
  testWidgets(
    'Returning to Dashboard after a pushed screen is popped reloads the figures without a manual refresh (DEF-19 regression)',
    (tester) async {
      final repo = _FakeDashboardRepository(28);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [dashboardRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            navigatorObservers: [appRouteObserver],
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('28.00'), findsOneWidget);

      // Simulate the user navigating to another screen (e.g. Devices,
      // pushed via the bottom NavigationBar) and completing a financial
      // operation there that changes the backend's dashboard figures.
      final dashboardContext = tester.element(find.byType(DashboardScreen));
      Navigator.of(dashboardContext).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Other screen')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Other screen'), findsOneWidget);

      repo.netProfit = 999;

      // Pop back to the Dashboard, as returning from that other screen
      // would.
      Navigator.of(tester.element(find.text('Other screen'))).pop();
      await tester.pumpAndSettle();

      expect(
        find.textContaining('999.00'),
        findsOneWidget,
        reason:
            'DEF-19: returning to the Dashboard after a pushed screen is '
            'popped must reload the figures automatically, not keep '
            'showing the stale value from before the push.',
      );
    },
  );

  testWidgets(
    'Without the route observer wired, the Dashboard keeps showing the stale figures (confirms the pre-fix failure mode)',
    (tester) async {
      final repo = _FakeDashboardRepository(28);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [dashboardRepositoryProvider.overrideWithValue(repo)],
          // No `navigatorObservers`, as the app was wired before this fix —
          // `didPopNext` never fires without the Navigator knowing about
          // `appRouteObserver`.
          child: MaterialApp(home: const DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('28.00'), findsOneWidget);

      final dashboardContext = tester.element(find.byType(DashboardScreen));
      Navigator.of(dashboardContext).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Other screen')),
        ),
      );
      await tester.pumpAndSettle();

      repo.netProfit = 999;

      Navigator.of(tester.element(find.text('Other screen'))).pop();
      await tester.pumpAndSettle();

      expect(find.textContaining('28.00'), findsOneWidget);
      expect(find.textContaining('999.00'), findsNothing);
    },
  );
}
