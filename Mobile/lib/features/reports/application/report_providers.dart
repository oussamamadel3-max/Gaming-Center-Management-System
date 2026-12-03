import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../data/report_models.dart';
import '../data/report_remote_data_source.dart';
import '../data/report_repository.dart';

export '../data/report_models.dart';

final reportRemoteDataSourceProvider = Provider(
  (ref) => ReportRemoteDataSource(ref.watch(dioProvider)),
);

final reportRepositoryProvider = Provider(
  (ref) =>
      ReportRepositoryImpl(remote: ref.watch(reportRemoteDataSourceProvider)),
);

class ReportUseCases {
  ReportUseCases(this._ref);
  final Ref _ref;
  ReportRepository get _repo => _ref.read(reportRepositoryProvider);

  Future<Result<SessionReportDto>> sessions(DateTime from, DateTime to) =>
      _repo.sessions(from, to);
  Future<Result<SalesReportDto>> sales(DateTime from, DateTime to) =>
      _repo.sales(from, to);
  Future<Result<OutgoingsReportDto>> outgoings(DateTime from, DateTime to) =>
      _repo.outgoings(from, to);
  Future<Result<ProfitReportDto>> profit(DateTime from, DateTime to) =>
      _repo.profit(from, to);
}

final reportUseCasesProvider = Provider((ref) => ReportUseCases(ref));
