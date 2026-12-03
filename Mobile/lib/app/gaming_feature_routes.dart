import 'package:go_router/go_router.dart';

import '../features/devices/presentation/device_detail_screen.dart';
import '../features/devices/presentation/devices_list_screen.dart';
import '../features/expenses/presentation/expenses_screen.dart';
import '../features/ledger/presentation/ledger_screen.dart';
import '../features/purchases/presentation/purchases_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/sales/presentation/sale_form_screen.dart';
import '../features/sales/presentation/sales_history_screen.dart';
import '../features/sessions/presentation/session_active_screen.dart';
import '../features/sessions/presentation/session_detail_screen.dart';

/// Feature `GoRoute`s nested under [AppRoutes.home].
List<RouteBase> buildGamingFeatureRoutes() => [
  GoRoute(
    path: 'devices',
    builder: DevicesListScreen.builder,
    routes: [
      GoRoute(
        path: ':deviceId/session',
        builder: SessionActiveScreen.builder,
      ),
      GoRoute(
        path: ':id',
        builder: DeviceDetailScreen.builder,
      ),
    ],
  ),
  GoRoute(
    path: 'sessions/:id',
    builder: SessionDetailScreen.builder,
  ),
  GoRoute(
    path: 'sales/new',
    builder: SaleFormScreen.builder,
  ),
  GoRoute(
    path: 'sales',
    builder: SalesHistoryScreen.builder,
  ),
  GoRoute(
    path: 'purchases',
    builder: PurchasesScreen.builder,
  ),
  GoRoute(
    path: 'expenses',
    builder: ExpensesScreen.builder,
  ),
  GoRoute(
    path: 'ledger',
    builder: LedgerScreen.builder,
  ),
  GoRoute(
    path: 'reports',
    builder: ReportsScreen.builder,
  ),
];
