import '../../../core/errors/result/result.dart';
import 'dashboard_models.dart';
import 'dashboard_remote_data_source.dart';

abstract interface class DashboardRepository {
  Future<Result<DashboardDto>> getDashboard(DashboardQuery query);
}

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({required DashboardRemoteDataSource remote})
    : _remote = remote;

  final DashboardRemoteDataSource _remote;

  @override
  Future<Result<DashboardDto>> getDashboard(DashboardQuery query) =>
      _remote.getDashboard(query);
}
