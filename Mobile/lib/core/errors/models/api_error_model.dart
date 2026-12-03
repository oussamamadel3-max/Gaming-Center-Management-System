// =============================================================================
// api_error_model.dart
// =============================================================================
// نموذج يمثل جسم الخطأ (Error Response Body) القادم من Backend.
//
// المسؤولية:
// - تحويل جسون الخاص بالأخطاء إلى مودل منظم.
// - الاحتفاظ بمعلومات الخطأ القادمة من الخادم.
// - توفير بيانات يستخدمها ErrorMapper لتحويلها إلى Failure.
//
// مثال Response (مطابق لـ API/Infrastructure/ApiResponse.cs):
// {
//   "success": false,
//   "code": "RESOURCE_NOT_FOUND",
//   "message": "المورد المطلوب غير موجود.",
//   "errors": {
//     "email": ["Invalid email"]
//   }
// }
//
// ملاحظة:
// حقل errors يستخدم غالباً مع أخطاء Validation (HTTP 422).
// =============================================================================

import 'package:freezed_annotation/freezed_annotation.dart';

part 'api_error_model.freezed.dart';
part 'api_error_model.g.dart';

/// Model يمثل استجابة الخطأ القادمة من Backend.
@freezed
abstract class ApiErrorModel with _$ApiErrorModel {
  const factory ApiErrorModel({
    /// حالة العملية، تكون false عند وجود خطأ.
    @Default(false) bool success,

    /// رمز الخطأ المعرف من Backend.
    ///
    /// Backend يرسل هذا الحقل باسم "code" (انظر API/Infrastructure/ApiResponse.cs)،
    /// لذلك وجب تحديد @JsonKey هنا رغم اختلاف اسم الخاصية في Dart.
    @JsonKey(name: 'code') String? errorCode,

    /// رسالة الخطأ القادمة من الخادم.
    ///
    /// تستخدم عادة في Logging أو Debugging
    /// وليس للعرض المباشر للمستخدم.
    String? message,

    /// أخطاء التحقق المرتبطة بالحقول.
    ///
    /// مثال:
    /// {
    ///   "email": ["Invalid email"],
    ///   "password": ["Too short"]
    /// }
    @Default({}) Map<String, List<String>> errors,

    /// وقت حدوث الخطأ من Backend.
    String? timestamp,
  }) = _ApiErrorModel;

  /// إنشاء Model من JSON القادم من Backend.
  factory ApiErrorModel.fromJson(Map<String, dynamic> json) =>
      _$ApiErrorModelFromJson(json);
}

extension ApiErrorModelExtension on ApiErrorModel {
  /// هل يحتوي الخطأ على تفاصيل Validation؟
  bool get hasValidationErrors => errors.isNotEmpty;

  /// يعيد أول رسالة Validation متوفرة.
  ///
  /// يستخدم للحالات البسيطة مثل عرض Snackbar.
  String? get firstValidationMessage {
    if (errors.isEmpty) return null;
    return errors.values.first.firstOrNull;
  }
}
