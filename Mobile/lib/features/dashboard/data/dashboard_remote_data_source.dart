import '../../../config/gaming_center_endpoints.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/network/api_client.dart';
import 'dashboard_models.dart';

/// Remote data source for `GET /api/Dashboard`.
class DashboardRemoteDataSource extends ApiClient {
  DashboardRemoteDataSource(super.dio);

  Future<Result<DashboardDto>> getDashboard(DashboardQuery query) {
    return get<DashboardDto>(
      GamingCenterEndpoints.dashboard,
      queryParameters: query.toQuery(),
      parser: (json) =>
          DashboardDto.fromJson((json as Map).cast<String, dynamic>()),
    );
  }
}
