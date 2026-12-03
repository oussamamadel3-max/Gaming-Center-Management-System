import '../../../core/errors/result/result.dart';
import 'report_models.dart';
import 'report_remote_data_source.dart';

abstract interface class ReportRepository {
  Future<Result<SessionReportDto>> sessions(DateTime from, DateTime to);
  Future<Result<SalesReportDto>> sales(DateTime from, DateTime to);
  Future<Result<OutgoingsReportDto>> outgoings(DateTime from, DateTime to);
  Future<Result<ProfitReportDto>> profit(DateTime from, DateTime to);
}

class ReportRepositoryImpl implements ReportRepository {
  ReportRepositoryImpl({required ReportRemoteDataSource remote})
    : _remote = remote;
  final ReportRemoteDataSource _remote;

  @override
  Future<Result<SessionReportDto>> sessions(DateTime from, DateTime to) =>
      _remote.sessions(from, to);

  @override
  Future<Result<SalesReportDto>> sales(DateTime from, DateTime to) =>
      _remote.sales(from, to);

  @override
  Future<Result<OutgoingsReportDto>> outgoings(DateTime from, DateTime to) =>
      _remote.outgoings(from, to);

  @override
  Future<Result<ProfitReportDto>> profit(DateTime from, DateTime to) =>
      _remote.profit(from, to);
}
