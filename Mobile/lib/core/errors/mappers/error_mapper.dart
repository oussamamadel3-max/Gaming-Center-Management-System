// =============================================================================
// error_mapper.dart
// =============================================================================
// يحول أخطاء طبقة Data Layer من ApiException إلى Failure.
// يطبق قواعد:
// 401 → UnauthorizedFailure
// 403 → ForbiddenFailure
// 404 → NotFoundFailure
// 422 → ValidationFailure
// 503 → ServerFailure(retryable: true)
// =500 → ServerFailure
// آخر الحالات → HttpErrorFailure

// هذا هو الجسر بين الطبقة التقنية والطبقة التي تعرض الأخطاء للمستخدم.

// المسؤوليات:
// - تصنيف الأخطاء حسب نوعها.
// - تحديد قابلية إعادة المحاولة.
// - تحويل أخطاء Backend إلى رسائل مناسبة للتطبيق.
// - فصل تفاصيل API عن الطبقات العليا.
//
// التدفق:
//   ApiException
//        ↓
//   ErrorMapper
//        ↓
//   Failure
//
// قواعد Retry:
// - Network / Timeout → قابلة للمحاولة مرة أخرى.
// - Authentication / Validation → لا تعاد تلقائياً.
// - Server Errors → حسب نوع الخطأ.
// =============================================================================

import '../codes/api_error_codes.dart';
import '../exceptions/api_exception.dart';
import '../failures/failure.dart';

/// يحول ApiException إلى Failure مفهوم للطبقات العليا.
abstract final class ErrorMapper {
  /// نقطة التحويل الرئيسية بين Data Layer و Domain Layer.
  ///
  /// يستدعى بعد التقاط ApiException من مصادر البيانات.
  static Failure map(ApiException exception) {
    return switch (exception) {
      NetworkException() => const Failure.network(),

      TimeoutException() => const Failure.timeout(),

      HttpException() => _mapHttpException(exception),

      ParseException(:final details) => Failure.parsing(details: details),

      UnexpectedException(:final exception, :final stackTrace) =>
        Failure.unexpected(exception: exception, stackTrace: stackTrace),
    };
  }

  /// تحويل أخطاء HTTP إلى Failure مناسب حسب Status Code.
  static Failure _mapHttpException(HttpException e) {
    // الرموز الحكومية تُحفظ كـ errorCode على ServerFailure أو HttpErrorFailure
    // وليست أنواعاً منفصلة من Failure.
    if (ApiErrorCodes.isLicenseError(e.errorCode)) {
      final message = ApiErrorCodes.getMessage(
        e.errorCode,
        fallback: 'حدث خطأ متعلق بالترخيص',
      );
      if (e.statusCode >= 500) {
        return ServerFailure(
          message: message,
          errorCode: e.errorCode,
          retryable: e.statusCode == 503,
        );
      }
      return HttpErrorFailure(
        statusCode: e.statusCode,
        message: message,
        errorCode: e.errorCode,
      );
    }

    return switch (e.statusCode) {
      // جلسة غير صالحة أو Token منتهي.
      401 => UnauthorizedFailure(
        message: ApiErrorCodes.getMessage(
          e.errorCode,
          fallback: 'انتهت جلستك، يرجى تسجيل الدخول',
        ),
      ),

      // المستخدم لا يملك صلاحية الوصول.
      403 => ForbiddenFailure(
        message: ApiErrorCodes.getMessage(
          e.errorCode,
          fallback: 'ليس لديك صلاحية للقيام بهذا الإجراء',
        ),
      ),

      // المورد المطلوب غير موجود.
      404 => NotFoundFailure(
        message: ApiErrorCodes.getMessage(
          e.errorCode,
          fallback: 'البيانات المطلوبة غير موجودة',
        ),
      ),

      // تعارض مع بيانات موجودة مسبقاً.
      409 => ConflictFailure(
        message: ApiErrorCodes.getMessage(
          e.errorCode,
          fallback: 'البيانات موجودة مسبقاً',
        ),
      ),

      // أخطاء الحقول القادمة من Backend.
      422 => ValidationFailure(
        message: ApiErrorCodes.getMessage(
          e.errorCode,
          fallback: 'يوجد أخطاء في البيانات المدخلة',
        ),
        errors: e.validationErrors,
      ),

      // الخدمة غير متاحة مؤقتاً ويمكن إعادة المحاولة.
      503 => ServerFailure(
        message: ApiErrorCodes.getMessage(
          e.errorCode,
          fallback: 'الخدمة غير متاحة مؤقتاً',
        ),
        errorCode: e.errorCode,
        retryable: true,
      ),

      // أخطاء الخادم الأخرى.
      //
      // لا يتم Retry تلقائياً إلا إذا تم تحديد ذلك صراحة.
      >= 500 => ServerFailure(
        message: ApiErrorCodes.getMessage(
          e.errorCode,
          fallback: 'حدث خطأ في الخادم',
        ),
        errorCode: e.errorCode,
        retryable: false,
      ),

      // أي Status Code غير معرف مسبقاً.
      _ => HttpErrorFailure(
        statusCode: e.statusCode,
        message: ApiErrorCodes.getMessage(
          e.errorCode,
          fallback: 'حدث خطأ غير متوقع (${e.statusCode})',
        ),
        errorCode: e.errorCode,
      ),
    };
  }
}
