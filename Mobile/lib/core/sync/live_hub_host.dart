import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signalr_netcore/iretry_policy.dart';
import 'package:signalr_netcore/signalr_client.dart';

import '../config/app_core_config.dart';
import '../session/auth_session_controller.dart';
import '../session/auth_session_state.dart';
import 'data_revision.dart';

/// Keeps retrying so a dropped network can reconnect without an in-app switch.
class _KeepTrying implements IRetryPolicy {
  @override
  int? nextRetryDelayInMilliseconds(RetryContext retryContext) {
    if (retryContext.previousRetryCount < 3) return 2000;
    return 10000;
  }
}

/// Connects to `/hubs/live` with the bearer token in the `Authorization` header.
/// A failed hub does not block ordinary HTTP. Long polling is used because the
/// websocket transport of this client puts the token in the query string.
class LiveHubHost extends ConsumerStatefulWidget {
  const LiveHubHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LiveHubHost> createState() => _LiveHubHostState();
}

class _LiveHubHostState extends ConsumerState<LiveHubHost>
    with WidgetsBindingObserver {
  HubConnection? _connection;
  var _starting = false;

  static const _events = [
    'StoreDataUpdated',
    'SubscriptionRenewed',
    'AccountSuspended',
    'AccountActivated',
    'AccountStateChanged',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authSessionProvider).isAuthenticated) {
        unawaited(_start());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_stop());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(authSessionProvider).isAuthenticated) {
      unawaited(_reconnect());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authSessionProvider, (previous, next) {
      if (next.isAuthenticated) {
        unawaited(_start());
      } else if (next.status != AuthSessionStatus.unknown) {
        unawaited(_stop());
      }
    });
    return widget.child;
  }

  Future<void> _reconnect() async {
    await _stop();
    await _start();
    if (mounted) {
      ref.read(dataRevisionProvider.notifier).bump();
    }
  }

  Future<void> _start() async {
    if (_starting || _connection != null || !mounted) return;
    if (!ref.read(authSessionProvider).isAuthenticated) return;

    _starting = true;
    HubConnection? connection;
    try {
      final base = ref.read(appCoreConfigProvider).baseUrl;
      final root = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
      connection = HubConnectionBuilder()
          .withUrl(
            '$root/hubs/live',
            options: HttpConnectionOptions(
              transport: HttpTransportType.LongPolling,
              requestTimeout: 120000,
              accessTokenFactory: () async {
                final token = await ref
                    .read(sessionStorageProvider)
                    .getAccessToken();
                return token ?? '';
              },
            ),
          )
          .withAutomaticReconnect(reconnectPolicy: _KeepTrying())
          .build();

      for (final name in _events) {
        connection.on(name, (_) {
          if (!mounted) return;
          ref.read(dataRevisionProvider.notifier).bump();
        });
      }
      connection.onreconnected(({connectionId}) {
        if (!mounted) return;
        ref.read(dataRevisionProvider.notifier).bump();
      });

      _connection = connection;
      await connection.start();
    } catch (_) {
      _connection = null;
      try {
        await connection?.stop();
      } catch (_) {}
    } finally {
      _starting = false;
    }
  }

  Future<void> _stop() async {
    final connection = _connection;
    _connection = null;
    if (connection == null) return;
    try {
      await connection.stop();
    } catch (_) {}
  }
}
