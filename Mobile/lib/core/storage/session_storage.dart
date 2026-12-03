import 'dart:convert';

import '../constants/storage_keys.dart';
import 'secure_storage_service.dart';
/// سياسة تخزين الجلسة.
///
/// يتم تخزين:
/// - رمز الوصول (Access Token) ورمز التحديث (Refresh Token)
///   في flutter_secure_storage فقط.
/// - نسخة مصغرة من بيانات المستخدم (مثل الاسم، الدور، والوحدة التنظيمية)
///   في flutter_secure_storage لتمكين عرض الواجهة أثناء العمل دون اتصال
///   وحتى اكتمال أول طلب `/api/me`.
///
/// قواعد الأمان:
/// - يمنع تخزين الرموز في SharedPreferences.
/// - يمنع تسجيل الرموز في السجلات (Logs).
/// - يمنع تخزين كلمات المرور أو أي بيانات شخصية حساسة.
///
/// TODO(auth-api):
/// تحديد الحقول المسموح بتخزينها بعد اعتماد تصنيف حساسية بيانات نموذج المستخدم.
///
///
///
///
/// يستخدم SecureStorageService لتخزين واسترجاع:
// 	access_token
// 	refresh_token
// 	بيانات المستخدم الأساسية (بصيغة JSON)

class SessionStorage {
  // خدمة التخزين الامنة للبيانات الحساس
  final SecureStorageService _secureStorage;

  //
  SessionStorage(this._secureStorage);

  /// يحفظ الـ access token والـ refresh token.
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _secureStorage.write(SecureStorageKeys.accessToken, accessToken);
    if (refreshToken != null) {
      await _secureStorage.write(SecureStorageKeys.refreshToken, refreshToken);
    }
  }

  /// يسترجع الـ access token.
  Future<String?> getAccessToken() =>
      _secureStorage.read(SecureStorageKeys.accessToken);

  /// يسترجع الـ refresh token.
  Future<String?> getRefreshToken() =>
      _secureStorage.read(SecureStorageKeys.refreshToken);

  /// يحفظ البيانات المستخدمة من الجلسة.
  Future<void> saveUserProfileJson(Map<String, dynamic> json) =>
      _secureStorage.write(SecureStorageKeys.userProfile, jsonEncode(json));

  /// يسترجع البيانات المستخدمة من الجلسة.
  Future<Map<String, dynamic>?> getUserProfileJson() async {
    final raw = await _secureStorage.read(SecureStorageKeys.userProfile);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  /// يتحقق من وجود جلسة مسجلة.
  /// true إذا كانت الجلسة مسجلة.
  Future<bool> hasSession() async => (await getAccessToken()) != null;

  /// يمسح الجلسة.
  /// يمسح الـ access token والـ refresh token والبيانات المستخدمة من الجلسة.
  Future<void> clear() async {
    await _secureStorage.delete(SecureStorageKeys.accessToken);
    await _secureStorage.delete(SecureStorageKeys.refreshToken);
    await _secureStorage.delete(SecureStorageKeys.userProfile);
  }
}
