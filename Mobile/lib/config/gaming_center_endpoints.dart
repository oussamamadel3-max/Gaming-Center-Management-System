// =============================================================================
// gaming_center_endpoints.dart
// =============================================================================
// Host-app API path config (not core/constants): real Gaming Center Backend
// routes, copied from each Controller's [Route]/[Http*] attributes.
// See: Backend/API/Controllers/{Auth,Devices,Sessions,Sales,Purchases,
// Expenses,Reports,Dashboard}Controller.cs.
//
// Consumed by AppCoreConfig.auth in main.dart and by each feature's
// data/ remote source under lib/features/*/data/ (TASK-019+).
// =============================================================================

/// Real Gaming Center REST paths for host wiring and feature data layers.
abstract final class GamingCenterEndpoints {
  GamingCenterEndpoints._();

  // Auth — AuthController.
  static const authLogin = '/api/Auth/login';
  static const authRefresh = '/api/Auth/refresh';
  static const authLogout = '/api/Auth/logout';
  static const authMe = '/api/Auth/me';
  static const authChangePassword = '/api/Auth/change-password';

  // Accounts — AccountsController. System owner only.
  static const accounts = '/api/Accounts';
  static String account(String userId) => '/api/Accounts/$userId';
  static String accountDisable(String userId) => '/api/Accounts/$userId/disable';
  static String accountEnable(String userId) => '/api/Accounts/$userId/enable';
  static String accountSubscription(String userId) =>
      '/api/Accounts/$userId/subscription';

  // Devices — DevicesController.
  static const devices = '/api/Devices';
  static String device(String id) => '/api/Devices/$id';
  static String deviceStatus(String id) => '/api/Devices/$id/status';

  // Sessions — SessionsController.
  static const sessions = '/api/Sessions';
  static String sessionStart(String deviceId) =>
      '/api/Sessions/start/$deviceId';
  static String sessionEnd(String sessionId) =>
      '/api/Sessions/$sessionId/end';
  static const sessionsActive = '/api/Sessions/active';
  static String session(String sessionId) => '/api/Sessions/$sessionId';

  // Sales — SalesController.
  static const sales = '/api/Sales';
  static String sale(String id) => '/api/Sales/$id';
  static const salesSuggest = '/api/Sales/suggest';

  // Purchases — PurchasesController.
  static const purchases = '/api/Purchases';
  static String purchase(String id) => '/api/Purchases/$id';

  // Expenses — ExpensesController.
  static const expenses = '/api/Expenses';
  static String expense(String id) => '/api/Expenses/$id';

  // Reports — ReportsController.
  static const reportsSessions = '/api/Reports/sessions';
  static const reportsSales = '/api/Reports/sales';
  static const reportsOutgoings = '/api/Reports/outgoings';
  static const reportsProfit = '/api/Reports/profit';
  static const reportsLedger = '/api/Reports/ledger';

  // Dashboard — DashboardController.
  static const dashboard = '/api/Dashboard';
}
