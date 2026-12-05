import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/features/dashboard/application/dashboard_providers.dart';
import 'package:app_core/features/dashboard/data/dashboard_repository.dart';
import 'package:app_core/features/dashboard/presentation/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDashboardRepository implements DashboardRepository {
  @override
  Future<Result<DashboardDto>> getDashboard(DashboardQuery query) async {
    return Success(
      DashboardDto(
        serverUtcNow: DateTime.utc(2026, 12, 3, 12),
        fromUtc: DateTime.utc(2026, 12, 3),
        toUtc: DateTime.utc(2026, 12, 3, 12),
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
        netProfit: 28,
      ),
    );
  }
}

void main() {
  testWidgets('Dashboard shows seven metric areas with USD amounts', (
    tester,
  ) async {
    // The redesigned Dashboard (`TASK-030`) is taller than the default
    // 800x600 test surface; without a taller surface, content past the
    // metric grid (status tiles, activity section) sits beyond the
    // Sliver's cache extent and is never mounted, so finders below would
    // find nothing even though the real widget tree is correct.
    tester.view.physicalSize = const Size(1200, 2800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepository(),
          ),
        ],
        child: const MaterialApp(
          home: DashboardScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('مرحباً، صاحب المركز 👋'), findsOneWidget);
    expect(find.text('إجمالي الإيرادات'), findsOneWidget);
    expect(find.text('إيراد اللعب'), findsOneWidget);
    expect(find.text('إيراد المبيعات'), findsOneWidget);
    expect(find.text('إجمالي المصروفات'), findsOneWidget);
    expect(find.textContaining('صافي الربح'), findsOneWidget);
    expect(find.textContaining('\$'), findsWidgets);
    expect(find.text('متاحة'), findsOneWidget);
    expect(find.text('مشغولة'), findsOneWidget);
    // Bottom `GcFloatingNav` shows these labels.
    expect(find.text('الأجهزة'), findsWidgets);
    expect(find.text('المبيعات'), findsWidgets);
    expect(find.text('التقارير'), findsWidgets);
  });
}
