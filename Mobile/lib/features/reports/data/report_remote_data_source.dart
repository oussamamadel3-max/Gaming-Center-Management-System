import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import 'report_models.dart';

class ReportRemoteDataSource extends ApiClient {
  ReportRemoteDataSource(super.dio);

  Map<String, dynamic> _q(DateTime from, DateTime to) => {
    'fromUtc': from.toUtc().toIso8601String(),
    'toUtc': to.toUtc().toIso8601String(),
  };

  Future<Result<SessionReportDto>> sessions(DateTime from, DateTime to) =>
      get(
        GamingCenterEndpoints.reportsSessions,
        queryParameters: _q(from, to),
        parser: (json) =>
            SessionReportDto.fromJson((json as Map).cast<String, dynamic>()),
      );

  Future<Result<SalesReportDto>> sales(DateTime from, DateTime to) => get(
    GamingCenterEndpoints.reportsSales,
    queryParameters: _q(from, to),
    parser: (json) =>
        SalesReportDto.fromJson((json as Map).cast<String, dynamic>()),
  );

  Future<Result<OutgoingsReportDto>> outgoings(DateTime from, DateTime to) =>
      get(
        GamingCenterEndpoints.reportsOutgoings,
        queryParameters: _q(from, to),
        parser: (json) =>
            OutgoingsReportDto.fromJson((json as Map).cast<String, dynamic>()),
      );

  Future<Result<ProfitReportDto>> profit(DateTime from, DateTime to) => get(
    GamingCenterEndpoints.reportsProfit,
    queryParameters: _q(from, to),
    parser: (json) =>
        ProfitReportDto.fromJson((json as Map).cast<String, dynamic>()),
  );
}
