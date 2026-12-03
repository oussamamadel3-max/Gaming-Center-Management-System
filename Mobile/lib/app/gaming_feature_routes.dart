import 'package:go_router/go_router.dart';

import 'placeholder_screen.dart';

/// Feature `GoRoute`s nested under [AppRoutes.home] (`app_core`), passed as
/// `featureRoutes` to `createAppRouter`. One route per screen in
/// `docs/SRS.md` §10.1.2 — see [GamingRoutes] for path constants.
///
/// Builders currently use [PlaceholderScreen]; replace each with the real
/// screen from `lib/features/<name>/presentation/` as `TASK-019`–`TASK-027`
/// land (see `lib/features/README.md`).
List<RouteBase> buildGamingFeatureRoutes() => [
  GoRoute(
    path: 'devices',
    builder: (context, state) => const PlaceholderScreen(title: 'الأجهزة'),
    routes: [
      GoRoute(
        path: ':id',
        builder: (context, state) => PlaceholderScreen(
          title: 'تفاصيل الجهاز — ${state.pathParameters['id']}',
        ),
      ),
      GoRoute(
        path: ':deviceId/session',
        builder: (context, state) => PlaceholderScreen(
          title: 'بدء وإنهاء الجلسة — ${state.pathParameters['deviceId']}',
        ),
      ),
    ],
  ),
  GoRoute(
    path: 'sessions/:id',
    builder: (context, state) => PlaceholderScreen(
      title: 'تفاصيل الجلسة — ${state.pathParameters['id']}',
    ),
  ),
  GoRoute(
    path: 'sales/new',
    builder: (context, state) =>
        const PlaceholderScreen(title: 'تسجيل المبيعات'),
  ),
  GoRoute(
    path: 'sales',
    builder: (context, state) =>
        const PlaceholderScreen(title: 'سجل المبيعات'),
  ),
  GoRoute(
    path: 'purchases',
    builder: (context, state) => const PlaceholderScreen(title: 'المشتريات'),
  ),
  GoRoute(
    path: 'expenses',
    builder: (context, state) =>
        const PlaceholderScreen(title: 'المصاريف التشغيلية'),
  ),
  GoRoute(
    path: 'ledger',
    builder: (context, state) =>
        const PlaceholderScreen(title: 'الوارد والصادر'),
  ),
  GoRoute(
    path: 'reports',
    builder: (context, state) => const PlaceholderScreen(title: 'التقارير'),
  ),
];
