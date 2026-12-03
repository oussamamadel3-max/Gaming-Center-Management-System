import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// ============================================================================
/// SecureStorageService
/// ============================================================================
/// طبقة تغليف حول FlutterSecureStorage.
/// يقوم ب : قراءة - كتابة - حذف قيمة واجدة - حذف الكل
///
/// المسؤوليات:
/// - توفير واجهة موحدة للتعامل مع التخزين الآمن.
/// - عزل بقية أجزاء التطبيق عن المكتبة الخارجية.
/// - تسهيل عملية الاختبار واستبدال آلية التخزين مستقبلاً.
///
/// يستخدم لتخزين البيانات الحساسة مثل:
/// - Access Token
/// - Refresh Token
/// - بيانات الجلسة الحساسة
/// ============================================================================
class SecureStorageService {
  /// خدمة التخزين الآمن للبيانات الحساسة.
  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
          );

  /// كتابة قيمة في التخزين الآمن.
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  /// قراءة قيمة من التخزين الآمن.
  Future<String?> read(String key) => _storage.read(key: key);

  /// حذف قيمة محددة من التخزين الآمن.
  Future<void> delete(String key) => _storage.delete(key: key);

  /// حذف جميع البيانات المخزنة.
  Future<void> deleteAll() => _storage.deleteAll();
}
