import 'package:pretty_dio_logger/pretty_dio_logger.dart';

/// ============================================================================
/// PrettyDioLogger
/// ============================================================================
/// Interceptor مخصص لتسجيل طلبات واستجابات HTTP أثناء التطوير.
///
/// ملاحظات:
/// - يُضاف فقط في بيئة التطوير (Debug).
/// - لا يُستخدم في Release لحماية البيانات الحساسة.
/// - إعدادات التسجيل تُحدد مستوى التفاصيل المعروضة أثناء التصحيح.
/// ============================================================================
final prettyLogInterceptor = PrettyDioLogger(
  requestHeader: false,
  requestBody: true,
  responseBody: true,
  responseHeader: false,
  compact: true,
);
