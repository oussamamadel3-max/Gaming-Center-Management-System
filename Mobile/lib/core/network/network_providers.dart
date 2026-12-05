import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_core_config.dart';
import '../session/auth_session_controller.dart';
import 'dio_client.dart';

/// Shared Dio instance wired to [AppCoreConfig] and [authSessionProvider].
final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appCoreConfigProvider);
  final sessionStorage = ref.watch(sessionStorageProvider);

  return DioClientSetup.build(
    config: config,
    sessionStorage: sessionStorage,
    onSessionExpired: () async {
      await ref.read(authSessionProvider.notifier).setSessionExpired();
    },
    onSubscriptionInactive: () {
      ref.read(authSessionProvider.notifier).setSubscriptionActive(false);
    },
  );
});
