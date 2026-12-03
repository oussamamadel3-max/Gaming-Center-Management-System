import 'dart:async';

import 'package:dio/dio.dart';

import '../../config/app_core_config.dart';
import '../../constants/auth_constants.dart';
import '../../constants/network_constants.dart';
import '../../errors/exceptions/api_exception.dart';
import '../../errors/failures/failure.dart';
import '../../errors/mappers/error_mapper.dart';
import '../../errors/result/result.dart';
import '../../storage/session_storage.dart';

class AuthInterceptor extends Interceptor {
  static const _retriedExtraKey = 'retried_after_refresh';

  final AppCoreConfig _config;
  final SessionStorage _sessionStorage;
  final Dio _refreshDio;
  final Dio _dio;
  final Future<void> Function() onSessionExpired;

  bool _isRefreshing = false;
  final List<Completer<bool>> _pendingRequests = [];

  AuthInterceptor({
    required AppCoreConfig config,
    required SessionStorage sessionStorage,
    required Dio refreshDio,
    required Dio dio,
    required this.onSessionExpired,
  }) : _config = config,
       _sessionStorage = sessionStorage,
       _refreshDio = refreshDio,
       _dio = dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isAuthEndpoint = _isAuthPath(options.path);

    if (!isAuthEndpoint) {
      final token = await _sessionStorage.getAccessToken();
      if (token != null) {
        options.headers[NetworkConstants.authorizationHeader] =
            '${NetworkConstants.bearerPrefix} $token';
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isAuthEndpoint = _isAuthPath(err.requestOptions.path);
    final alreadyRetried = err.requestOptions.extra[_retriedExtraKey] == true;

    if (err.response?.statusCode != 401 || isAuthEndpoint || alreadyRetried) {
      return handler.next(err);
    }

    if (_isRefreshing) {
      final completer = Completer<bool>();
      _pendingRequests.add(completer);
      final refreshed = await completer.future;
      if (!refreshed) {
        return handler.next(err);
      }
      await _resolveRetry(handler, err);
      return;
    }

    _isRefreshing = true;
    try {
      await _refreshAndRetry(err, handler);
    } catch (e, stackTrace) {
      _completePending(false);
      handler.next(
        DioException(
          requestOptions: err.requestOptions,
          error: UnexpectedException(exception: e, stackTrace: stackTrace),
        ),
      );
    } finally {
      _isRefreshing = false;
    }
  }

  bool _isAuthPath(String path) {
    final auth = _config.auth;
    return path.contains(auth.login) || path.contains(auth.refresh);
  }

  Future<void> _refreshAndRetry(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final String? refreshToken;
    try {
      refreshToken = await _sessionStorage.getRefreshToken();
    } catch (e, stackTrace) {
      _completePending(false);
      handler.next(
        DioException(
          requestOptions: err.requestOptions,
          error: UnexpectedException(exception: e, stackTrace: stackTrace),
        ),
      );
      return;
    }

    if (refreshToken == null) {
      _completePending(false);
      await _expireSession();
      handler.next(err);
      return;
    }

    final refresh = await _refreshAccessToken(refreshToken);
    switch (refresh.result) {
      case Success(data: final tokens):
        try {
          await _sessionStorage.saveTokens(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
          );
        } catch (e, stackTrace) {
          _completePending(false);
          handler.next(
            DioException(
              requestOptions: err.requestOptions,
              error: UnexpectedException(exception: e, stackTrace: stackTrace),
            ),
          );
          return;
        }
        _completePending(true);
        await _resolveRetry(handler, err);
      case Failure_(failure: final failure):
        _completePending(false);
        if (_isSessionDead(failure)) {
          await _expireSession();
          handler.next(err);
        } else {
          handler.next(refresh.transportError ?? err);
        }
    }
  }

  Future<({Result<_TokenPair> result, DioException? transportError})>
  _refreshAccessToken(String refreshToken) async {
    final refreshPath = _config.auth.refresh;
    try {
      final response = await _refreshDio.post(
        refreshPath,
        data: _config.bodyForRefresh(refreshToken),
      );

      final raw = response.data;
      final data = (raw is Map && raw.containsKey(ApiEnvelopeKeys.data))
          ? raw[ApiEnvelopeKeys.data]
          : raw;
      if (data is! Map) {
        const parse = ParseException(details: 'Invalid refresh payload');
        return _refreshOutcome(
          Failure_<_TokenPair>(ErrorMapper.map(parse)),
          DioException(
            requestOptions: RequestOptions(path: refreshPath),
            error: parse,
          ),
        );
      }

      final accessToken = _config.parseAccessToken(data);
      if (accessToken == null || accessToken.isEmpty) {
        return _refreshOutcome(const Failure_<_TokenPair>(UnauthorizedFailure()));
      }

      return _refreshOutcome(
        Success(
          _TokenPair(
            accessToken: accessToken,
            refreshToken: _config.parseRefreshToken(data),
          ),
        ),
      );
    } on DioException catch (e) {
      final apiException = e.error;
      if (apiException is ApiException) {
        return _refreshOutcome(
          Failure_<_TokenPair>(ErrorMapper.map(apiException)),
          e,
        );
      }
      return _refreshOutcome(
        Failure_<_TokenPair>(
          ErrorMapper.map(
            UnexpectedException(exception: e, stackTrace: e.stackTrace),
          ),
        ),
        e,
      );
    } catch (e, stackTrace) {
      final parse = ParseException(
        details: e.toString(),
        stackTrace: stackTrace,
      );
      return _refreshOutcome(
        Failure_<_TokenPair>(ErrorMapper.map(parse)),
        DioException(
          requestOptions: RequestOptions(path: refreshPath),
          error: parse,
        ),
      );
    }
  }

  ({Result<_TokenPair> result, DioException? transportError}) _refreshOutcome(
    Result<_TokenPair> result, [
    DioException? transportError,
  ]) => (result: result, transportError: transportError);

  Future<void> _resolveRetry(
    ErrorInterceptorHandler handler,
    DioException original,
  ) async {
    try {
      handler.resolve(await _retry(original.requestOptions));
    } on DioException catch (e) {
      handler.next(e);
    } catch (e, stackTrace) {
      handler.next(
        DioException(
          requestOptions: original.requestOptions,
          error: UnexpectedException(exception: e, stackTrace: stackTrace),
        ),
      );
    }
  }

  Future<Response<dynamic>> _retry(RequestOptions requestOptions) {
    return _dio.fetch(
      requestOptions.copyWith(
        extra: {...requestOptions.extra, _retriedExtraKey: true},
      ),
    );
  }

  void _completePending(bool success) {
    for (final completer in _pendingRequests) {
      if (!completer.isCompleted) {
        completer.complete(success);
      }
    }
    _pendingRequests.clear();
  }

  Future<void> _expireSession() async {
    try {
      await _sessionStorage.clear();
    } catch (_) {}
    await onSessionExpired();
  }

  bool _isSessionDead(Failure failure) =>
      failure is UnauthorizedFailure || failure is ForbiddenFailure;
}

class _TokenPair {
  const _TokenPair({required this.accessToken, this.refreshToken});

  final String accessToken;
  final String? refreshToken;
}
