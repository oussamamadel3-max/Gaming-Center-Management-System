# app_core

حزمة Flutter مشتركة (Riverpod فقط) للشبكة، الأخطاء، الجلسة، الراوتر، الثيم، والترجمة.

## الاستخدام في مشروع جديد

### 1. أضف الاعتماد

```yaml
dependencies:
  app_core:
    path: ../flutter-software-engineering/packages/app_core
```

### 2. في `main.dart`

```dart
import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        appCoreConfigProvider.overrideWithValue(
          AppCoreConfig(baseUrl: 'https://api.example.com'),
        ),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MyApp(),
    ),
  );
}
```

### 3. Endpoints ومسارات الفيتشرز

- `AppCoreConfig.auth` — login / refresh / logout / me
- `AppEndpoints` في التطبيق — مسارات الأعمال (`lib/core/network/endpoints/app_endpoints.dart`)
- `AppRoutes` في التطبيق — مسارات الفيتشرز فقط؛ المسارات الأساسية في الحزمة

### 4. الراوتر

```dart
final appRouterProvider = Provider<GoRouter>((ref) {
  return createAppRouter(
    ref: ref,
    pages: AppRouterPages(
      splash: (_, __) => const SplashPage(),
      login: (_, __) => const LoginPage(),
      home: (_, __) => const HomePage(),
      sessionExpired: (_, __) => const SessionExpiredPage(),
    ),
    featureRoutes: [/* GoRoute lists from features */],
  );
});
```

### 5. Dio

```dart
final dio = ref.watch(dioProvider);
```

## الثوابت العامة (`constants/`)

| الملف | المحتوى |
|---|---|
| `storage_keys.dart` | مفاتيح secure storage + SharedPreferences |
| `network_constants.dart` | timeouts، headers، Authorization |
| `auth_constants.dart` | مسارات auth افتراضية، مفاتيح JSON للتوكن |
| `locale_constants.dart` | `kSupportedLocales`, `kDefaultLocale` |
| `app_constant.dart` | `AppConstant` — مفاتيح فورم login عامة (username, password, providerId…) |

استيراد: `import 'package:app_core/app_core.dart';`

## AppEndpoints (هميات في الحزمة)

| في `app_core` (`network/endpoints/`) | في التطبيق |
|---|---|
| `AuthEndpointsContract` | قيم login/refresh… أو `AuthEndpoints` في `AppCoreConfig` |
| `CoursesEndpointsContract` | مسارات GIS/دوراتك الفعلية |
| `AttendanceEndpointsContract` | upload/fetch/submit |
| `GisEndpointsContract`, `ReportsEndpointsContract`… | قيم API مشروعك |
| `EndpointPath`, `ResourceEndpointsMixin` | `class AppEndpoints implements …` |

```dart
// lib/core/network/endpoints/app_endpoints.dart
class AppEndpoints
    with ResourceEndpointsMixin
    implements
        CoursesEndpointsContract,
        AttendanceEndpointsContract,
        GisEndpointsContract {
  AppEndpoints._();
  static const baseUrl = 'https://api.example-gov.sy';

  // Auth — or rely on AppCoreConfig.auth
  static const login = DefaultAuthPaths.login;

  // Courses
  static const list = '/api/courses/get-courses';
  @override String get collection => list;
  @override String get resource => '/api/courses/get-courses/:id';
  @override String close(String id) =>
      EndpointPath.withParams('/api/courses/close-courses/:id', id: id);

  // Attendance
  @override String upload(String courseId) =>
      EndpointPath.withParams('/api/courses/:id/upload-attendance', id: courseId);
  ...
}
```

## AppRole و AppPermissions (هميات في الحزمة)

| في `app_core` (`access/`) | في التطبيق (`lib/core/constants/`) |
|---|---|
| `AppRoleContract` — عقد الدور | `enum StaffRole implements AppRoleContract` |
| `AppPermissionContract` — عقد القسم/الصلاحية | `enum AppSection implements AppPermissionContract` |
| `AppPermissionMatrix`, `AppRoutePermissionMap` | `kRoleMenuAccess`, `kRouteSectionMap` |
| `RoleAccessPolicy`, `AppRoleLookup` | قيم GIS/مشروعك المحددة |

```dart
// lib/core/constants/app_roles.dart
enum StaffRole implements AppRoleContract {
  admin('ADMIN');
  const StaffRole(this.code);
  @override
  final String code;
}

// lib/core/constants/app_permissions.dart
enum AppSection implements AppPermissionContract {
  settings('settings');
  const AppSection(this.key);
  @override
  final String key;
}

const kRouteSectionMap = {'/home/settings': AppSection.settings};
const kRoleMenuAccess = {
  StaffRole.admin: {AppSection.settings},
};

final rolePolicy = RoleAccessPolicy.fromRoles(
  roles: StaffRole.values,
  routeToPermission: kRouteSectionMap,
  rolePermissions: kRoleMenuAccess,
);

AppCoreConfig(
  baseUrl: 'https://api.example.com',
  roleAllows: rolePolicy.allows,
);
```

الجلسة تحفظ `role_code` كنص. التطبيق يحوّله عبر `StaffRole.values.fromCode`.

## ما تبقى في التطبيق (ليس في الحزمة)

- `lib/features/` — كل الشاشات والفيتشرز
- `AppEndpoints` — مسارات API الخاصة بالمشروع
- `AppRoutes` — مسارات الفيتشرز (يمكن توسيع المسارات الأساسية)
- أدوار/صلاحيات المشروع — عبر `AppCoreConfig.roleAllows`

## Riverpod فقط

لا تستخدم BLoC مع هذه الحزمة. المتحكم = `ViewModel extends AsyncNotifier` أو `Notifier`.
