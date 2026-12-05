import 'package:go_router/go_router.dart';

import '../features/accounts/presentation/account_screens.dart';
import '../features/devices/presentation/device_detail_screen.dart';
import '../features/devices/presentation/devices_list_screen.dart';
import '../features/ledger/presentation/ledger_screen.dart';
import '../features/purchases/presentation/purchases_expenses_screen.dart';
import '../features/profile/presentation/profile_screens.dart';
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
    builder: PurchasesExpensesScreen.builder,
  ),
  GoRoute(
    path: 'ledger',
    builder: LedgerScreen.builder,
  ),
  GoRoute(
    path: 'reports',
    builder: ReportsScreen.builder,
  ),
  GoRoute(
    path: 'accounts',
    builder: AccountsListScreen.builder,
    routes: [
      GoRoute(
        path: 'new',
        builder: AccountCreateScreen.builder,
      ),
      GoRoute(
        path: ':userId',
        builder: AccountDetailScreen.builder,
        routes: [
          GoRoute(
            path: 'renew',
            builder: SubscriptionRenewScreen.builder,
          ),
        ],
      ),
    ],
  ),
  GoRoute(
    path: 'profile',
    builder: ProfileScreen.builder,
  ),
  GoRoute(
    path: 'change-password',
    builder: ChangePasswordScreen.builder,
  ),
  GoRoute(
    path: 'subscription-expired',
    builder: SubscriptionExpiredScreen.builder,
  ),
];
