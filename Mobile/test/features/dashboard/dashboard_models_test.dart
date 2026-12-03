import 'package:app_core/features/dashboard/data/dashboard_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DashboardDto parses period metrics and computed totals', () {
    final dto = DashboardDto.fromJson({
      'serverUtcNow': '2026-12-03T12:00:00+00:00',
      'fromUtc': '2026-12-03T00:00:00+00:00',
      'toUtc': '2026-12-03T12:00:00+00:00',
      'availableDevices': 3,
      'busyDevices': 2,
      'maintenanceDevices': 1,
      'disabledDevices': 0,
      'activeSessions': 2,
      'completedSessionsCount': 5,
      'salesCount': 8,
      'playRevenue': 40.0,
      'salesRevenue': 25.5,
      'purchases': 10.0,
      'operationalExpenses': 5.25,
      'totalRevenue': 65.5,
      'totalExpenses': 15.25,
      'netProfit': 50.25,
    });

    expect(dto.availableDevices, 3);
    expect(dto.busyDevices, 2);
    expect(dto.totalRevenue, 65.5);
    expect(dto.totalExpenses, 15.25);
    expect(dto.netProfit, 50.25);
  });

  test('DashboardDto recomputes totals when backend omits them', () {
    final dto = DashboardDto.fromJson({
      'serverUtcNow': '2026-12-03T12:00:00+00:00',
      'fromUtc': '2026-12-03T00:00:00+00:00',
      'toUtc': '2026-12-03T12:00:00+00:00',
      'availableDevices': 1,
      'busyDevices': 0,
      'maintenanceDevices': 0,
      'disabledDevices': 0,
      'activeSessions': 0,
      'completedSessionsCount': 0,
      'salesCount': 0,
      'playRevenue': 10,
      'salesRevenue': 5,
      'purchases': 2,
      'operationalExpenses': 1,
    });

    expect(dto.totalRevenue, 15);
    expect(dto.totalExpenses, 3);
    expect(dto.netProfit, 12);
  });

  test('DashboardQuery.forPeriod today sends empty query (server default)', () {
    expect(DashboardQuery.forPeriod(DashboardPeriod.today).toQuery(), isEmpty);
  });
}
