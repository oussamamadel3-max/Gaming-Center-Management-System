// =============================================================================
// api_error_codes.dart
// =============================================================================
// تعريف أكواد الأخطاء القادمة من Backend وتحويلها إلى رسائل مفهومة للمستخدم.
//
// المبدأ:
// Backend يرسل Code ثابت مثل:
// - USER_NOT_FOUND
// - LICENSE_EXPIRED
//
// و Flutter مسؤول عن:
// - ترجمة الكود إلى رسالة مناسبة.
// - دعم التعريب.
// - توحيد تجربة عرض الأخطاء.
//
// الفوائد:
// - عدم الاعتماد على نصوص Backend مباشرة.
// - إمكانية تغيير الرسائل من التطبيق.
// - فصل Business Error Codes عن UI.
//
// التدفق:
// Backend Error Code
//        ↓
// ApiErrorCodes
//        ↓
// User Message
// =============================================================================

/// يحتوي جميع أكواد الأخطاء المعروفة من Backend
/// وقواعد التعامل معها داخل التطبيق.
abstract final class ApiErrorCodes {
  // ==========================================================================
  // User Errors
  // ==========================================================================

  static const String userNotFound = 'USER_NOT_FOUND';
  static const String userAlreadyExists = 'USER_ALREADY_EXISTS';
  static const String userInactive = 'USER_INACTIVE';
  static const String userBlocked = 'USER_BLOCKED';

  // ==========================================================================
  // Authentication Errors
  // ==========================================================================

  static const String invalidCredentials = 'INVALID_CREDENTIALS';
  static const String tokenExpired = 'TOKEN_EXPIRED';
  static const String tokenInvalid = 'TOKEN_INVALID';
  static const String refreshTokenExpired = 'REFRESH_TOKEN_EXPIRED';
  static const String tooManyLoginAttempts = 'TOO_MANY_LOGIN_ATTEMPTS';

  // ==========================================================================
  // License Errors
  // ==========================================================================

  static const String licenseNotFound = 'LICENSE_NOT_FOUND';
  static const String licenseExpired = 'LICENSE_EXPIRED';
  static const String licenseInvalid = 'LICENSE_INVALID';
  static const String deviceNotBound = 'DEVICE_NOT_BOUND';
  static const String deviceMismatch = 'DEVICE_MISMATCH';
  static const String transferPending = 'TRANSFER_PENDING';
  static const String transferNotAllowed = 'TRANSFER_NOT_ALLOWED';
  static const String locationAnomaly = 'LOCATION_ANOMALY';

  // ==========================================================================
  // Data Errors
  // ==========================================================================

  static const String validationError = 'VALIDATION_ERROR';
  static const String duplicateEntry = 'DUPLICATE_ENTRY';
  static const String resourceNotFound = 'RESOURCE_NOT_FOUND';
  static const String foreignKeyViolation = 'FOREIGN_KEY_VIOLATION';

  // ==========================================================================
  // Server Errors
  // ==========================================================================

  static const String internalServerError = 'INTERNAL_SERVER_ERROR';
  static const String serviceUnavailable = 'SERVICE_UNAVAILABLE';
  static const String maintenanceMode = 'MAINTENANCE_MODE';

  // ==========================================================================
  // Error Code → User Message Mapping
  // ==========================================================================

  static const Map<String, String> _messages = {
    // Users
    userNotFound: 'المستخدم غير موجود',
    userAlreadyExists: 'هذا المستخدم مسجل مسبقاً',
    userInactive: 'الحساب غير مفعّل، يرجى التواصل مع الإدارة',
    userBlocked: 'تم حظر هذا الحساب',

    // Authentication
    invalidCredentials: 'اسم المستخدم أو كلمة المرور غير صحيحة',
    tokenExpired: 'انتهت جلستك، يرجى تسجيل الدخول',
    tokenInvalid: 'جلسة غير صالحة، يرجى إعادة تسجيل الدخول',
    refreshTokenExpired: 'انتهت جلستك، يرجى تسجيل الدخول مجدداً',
    tooManyLoginAttempts: 'تجاوزت عدد محاولات تسجيل الدخول المسموحة',

    // License
    licenseNotFound: 'لا يوجد ترخيص مرتبط بهذا الجهاز',
    licenseExpired: 'انتهت صلاحية الترخيص',
    licenseInvalid: 'رمز الترخيص غير صالح',
    deviceNotBound: 'هذا الجهاز غير مرتبط بأي ترخيص',
    deviceMismatch: 'لا يتطابق هذا الجهاز مع الترخيص المسجل',
    transferPending: 'طلب النقل قيد الانتظار، يرجى الانتظار حتى الموافقة',
    transferNotAllowed: 'نقل الترخيص غير مسموح في الوقت الحالي',
    locationAnomaly: 'تم رصد موقع غير معتاد، يرجى التحقق من هويتك',

    // Data
    validationError: 'البيانات المدخلة غير صحيحة',
    duplicateEntry: 'البيانات موجودة مسبقاً',
    resourceNotFound: 'المورد المطلوب غير موجود',
    foreignKeyViolation: 'لا يمكن حذف هذا العنصر لارتباطه ببيانات أخرى',

    // Server
    internalServerError: 'حدث خطأ داخلي في الخادم',
    serviceUnavailable: 'الخدمة غير متاحة مؤقتاً',
    maintenanceMode: 'النظام في وضع الصيانة، يرجى المحاولة لاحقاً',
  };

  /// يعيد الرسالة المناسبة لكود الخطأ.
  ///
  /// يستخدم fallback عندما لا يكون الكود معروفاً.
  static String getMessage(String? code, {String? fallback}) {
    if (code == null) {
      return fallback ?? 'حدث خطأ غير متوقع';
    }

    return _messages[code] ?? fallback ?? 'حدث خطأ: $code';
  }

  /// هل الخطأ يحتاج إلى إنشاء جلسة جديدة؟
  ///
  /// يستخدم لتوجيه المستخدم إلى Login.
  static bool requiresReauth(String? code) =>
      {tokenExpired, tokenInvalid, refreshTokenExpired}.contains(code);

  /// هل الخطأ متعلق بنظام الترخيص؟
  ///
  /// يستخدم لتطبيق منطق خاص بال Licensing.
  static bool isLicenseError(String? code) => {
    licenseNotFound,
    licenseExpired,
    licenseInvalid,
    deviceNotBound,
    deviceMismatch,
    transferPending,
    transferNotAllowed,
    locationAnomaly,
  }.contains(code);
}
