import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_core_config.dart';
import '../storage/session_storage.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/log_interceptor.dart';

class DioClientSetup {
  static Dio build({
    required AppCoreConfig config,
    required SessionStorage sessionStorage,
    required Future<void> Function() onSessionExpired,
    void Function()? onSubscriptionInactive,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: config.baseUrl,
        connectTimeout: config.connectTimeout,
        receiveTimeout: config.receiveTimeout,
        sendTimeout: config.sendTimeout,
        headers: config.defaultHeaders,
      ),
    );

    if (config.httpClientAdapter != null) {
      dio.httpClientAdapter = config.httpClientAdapter!;
    }

    final refreshDio = Dio(dio.options);
    if (config.httpClientAdapter != null) {
      refreshDio.httpClientAdapter = config.httpClientAdapter!;
    }
    refreshDio.interceptors.add(ErrorInterceptor());

    dio.interceptors.addAll([
      AuthInterceptor(
        config: config,
        sessionStorage: sessionStorage,
        refreshDio: refreshDio,
        dio: dio,
        onSessionExpired: onSessionExpired,
      ),
      if (kDebugMode) prettyLogInterceptor,
      ErrorInterceptor(onSubscriptionInactive: onSubscriptionInactive),
    ]);

    return dio;
  }
}
