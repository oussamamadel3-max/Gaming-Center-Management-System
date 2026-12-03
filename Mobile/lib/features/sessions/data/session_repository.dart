import '../../../core/errors/result/result.dart';
import 'session_models.dart';
import 'session_remote_data_source.dart';

abstract interface class SessionRepository {
  Future<Result<StartSessionResponse>> start(String deviceId);

  Future<Result<GamingSessionDto>> end(
    String sessionId,
    EndSessionRequest request,
  );

  Future<Result<List<ActiveSessionDto>>> listActive();

  Future<Result<GamingSessionDto>> getById(String sessionId);

  Future<Result<List<SaleDto>>> listSales({
    required DateTime fromUtc,
    required DateTime toUtc,
  });
}

class SessionRepositoryImpl implements SessionRepository {
  SessionRepositoryImpl({required SessionRemoteDataSource remote})
    : _remote = remote;

  final SessionRemoteDataSource _remote;

  @override
  Future<Result<StartSessionResponse>> start(String deviceId) =>
      _remote.start(deviceId);

  @override
  Future<Result<GamingSessionDto>> end(
    String sessionId,
    EndSessionRequest request,
  ) => _remote.end(sessionId, request);

  @override
  Future<Result<List<ActiveSessionDto>>> listActive() => _remote.listActive();

  @override
  Future<Result<GamingSessionDto>> getById(String sessionId) =>
      _remote.getById(sessionId);

  @override
  Future<Result<List<SaleDto>>> listSales({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) => _remote.listSales(fromUtc: fromUtc, toUtc: toUtc);
}