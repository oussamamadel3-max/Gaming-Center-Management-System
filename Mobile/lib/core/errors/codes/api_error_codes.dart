// =============================================================================
// api_error_codes.dart
// =============================================================================
// تعريف أكواد الأخطاء القادمة من Backend (Gaming Center API) وتحويلها إلى
// رسائل مفهومة للمستخدم.
//
// المصدر: أكواد الأخطاء الحرفية المستخدمة في Backend —
// API/Middleware/ErrorHandlingMiddleware.cs، API/Middleware/CsrfValidationMiddleware.cs،
// API/Extensions/JwtAuthenticationExtensions.cs، و Application/Exceptions/*.
// الرسائل هنا مطابقة لنص الرسالة الافتراضية في كل استثناء/معالج على الخادم.
//
// التدفق:
// Backend Error Code (حقل "code" في ApiResponse.Error)
//        ↓
// ApiErrorCodes
//        ↓
// User Message
// =============================================================================

/// يحتوي جميع أكواد الأخطاء المعروفة من Backend (Gaming Center API)
/// وقواعد التعامل معها داخل التطبيق.
abstract final class ApiErrorCodes {
  // ==========================================================================
  // Request Errors
  // ==========================================================================

  static const String badRequest = 'BAD_REQUEST';
  static const String conflict = 'CONFLICT';
  static const String validationError = 'VALIDATION_ERROR';

  // ==========================================================================
  // Auth / Access Errors
  // ==========================================================================

  static const String unauthorized = 'UNAUTHORIZED';
  static const String unauthorizedAccess = 'UNAUTHORIZED_ACCESS';
  static const String forbidden = 'FORBIDDEN';
  static const String forbiddenAccess = 'FORBIDDEN_ACCESS';
  static const String csrfMissing = 'CSRF_MISSING';
  static const String csrfInvalid = 'CSRF_INVALID';

  // ==========================================================================
  // Not Found Errors
  // ==========================================================================

  static const String notFound = 'NOT_FOUND';
  static const String resourceNotFound = 'RESOURCE_NOT_FOUND';

  // ==========================================================================
  // Server / Database Errors
  // ==========================================================================

  static const String databaseConflict = 'DATABASE_CONFLICT';
  static const String databaseError = 'DATABASE_ERROR';
  static const String unexpectedServerError = 'UNEXPECTED_SERVER_ERROR';

  // ==========================================================================
  // Error Code → User Message Mapping
  // ==========================================================================

  static const Map<String, String> _messages = {
    badRequest: 'طلب غير صالح.',
    conflict: 'تعارض في البيانات.',
    validationError: 'خطأ في التحقق من البيانات.',

    unauthorized: 'يجب تسجيل الدخول للمتابعة.',
    unauthorizedAccess: 'غير مسموح بالوصول لهذا المورد.',
    forbidden: 'غير مصرح بتنفيذ هذه العملية.',
    forbiddenAccess: 'ليس لديك الصلاحية المطلوبة.',
    csrfMissing: 'رمز CSRF مفقود.',
    csrfInvalid: 'رمز CSRF غير صالح.',

    notFound: 'العنصر المطلوب غير موجود.',
    resourceNotFound: 'المورد المطلوب غير موجود.',

    databaseConflict: 'تعارض في البيانات: القيمة موجودة مسبقاً.',
    databaseError: 'حدث خطأ أثناء حفظ البيانات في قاعدة البيانات.',
    unexpectedServerError: 'عذراً، حدث خطأ غير متوقع أثناء معالجة طلبك.',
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
}
