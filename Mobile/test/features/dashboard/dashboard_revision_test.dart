import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/core/sync/data_revision.dart';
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
        serverUtcNow: DateTime.utc(2026, 12, 5, 12),
        fromUtc: DateTime.utc(2026, 12, 5),
        toUtc: DateTime.utc(2026, 12, 5, 12),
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
    'A data revision bump reloads the dashboard without a manual pull',
    (tester) async {
      final repo = _FakeDashboardRepository(28);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [dashboardRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('28.00'), findsOneWidget);

      repo.netProfit = 41;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(DashboardScreen)),
      );
      container.read(dataRevisionProvider.notifier).bump();
      await tester.pumpAndSettle();

      expect(find.textContaining('41.00'), findsOneWidget);
      expect(find.textContaining('28.00'), findsNothing);
    },
  );
}
