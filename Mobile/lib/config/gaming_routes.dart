/// Feature-screen navigation paths for the Gaming Center host app.
///
/// Host-level config (not `core/constants` / `core/router`): path strings only.
/// Real `GoRoute` builders live in `app/gaming_feature_routes.dart` and point
/// at `lib/features/*/presentation` screens as Group 7 tasks land.
///
/// One route per screen in `docs/SRS.md` §10.1.2. Shell routes
/// (`splash`/`login`/`home`/`sessionExpired`/`permissionDenied`) stay in
/// [AppRoutes]. `home` itself becomes the Dashboard (`TASK-027`).
abstract final class GamingRoutes {
  GamingRoutes._();

  static const devices = '/home/devices';
  static String deviceDetail(String id) => '/home/devices/$id';

  /// بدء/إنهاء الجلسة لجهاز معيّن (SRS §10.1.2 "بدء وإنهاء الجلسة").
  static String deviceSession(String deviceId) =>
      '/home/devices/$deviceId/session';

  /// تفاصيل جلسة منتهية أو نشطة (SRS §10.1.2 "تفاصيل الجلسة").
  static String sessionDetail(String id) => '/home/sessions/$id';

  static const saleNew = '/home/sales/new';
  static const salesHistory = '/home/sales';
  static const purchases = '/home/purchases';
  static const expenses = '/home/expenses';

  /// الوارد والصادر (SRS §10.1.2، `FR-021`).
  static const ledger = '/home/ledger';

  static const reports = '/home/reports';
}
