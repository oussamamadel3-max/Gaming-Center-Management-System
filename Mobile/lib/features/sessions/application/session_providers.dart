import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../data/session_models.dart';
import '../data/session_remote_data_source.dart';
import '../data/session_repository.dart';

export '../data/session_models.dart';

final sessionRemoteDataSourceProvider = Provider<SessionRemoteDataSource>((
  ref,
) {
  return SessionRemoteDataSource(ref.watch(dioProvider));
});

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  return SessionRepositoryImpl(
    remote: ref.watch(sessionRemoteDataSourceProvider),
  );
});

class SessionUseCases {
  SessionUseCases(this._ref);

  final Ref _ref;

  SessionRepository get _repo => _ref.read(sessionRepositoryProvider);

  Future<Result<StartSessionResponse>> start(String deviceId) =>
      _repo.start(deviceId);

  Future<Result<GamingSessionDto>> end(
    String sessionId,
    EndSessionRequest request,
  ) => _repo.end(sessionId, request);

  Future<Result<List<ActiveSessionDto>>> listActive() => _repo.listActive();

  Future<Result<GamingSessionDto>> getById(String sessionId) =>
      _repo.getById(sessionId);

  Future<Result<List<SaleDto>>> listSales({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) => _repo.listSales(fromUtc: fromUtc, toUtc: toUtc);
}

final sessionUseCasesProvider = Provider<SessionUseCases>(
  (ref) => SessionUseCases(ref),
);