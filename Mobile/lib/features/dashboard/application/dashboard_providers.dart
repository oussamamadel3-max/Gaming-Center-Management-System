import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/result/result.dart';
import '../../../core/network/network_providers.dart';
import '../data/dashboard_models.dart';
import '../data/dashboard_remote_data_source.dart';
import '../data/dashboard_repository.dart';

export '../data/dashboard_models.dart';

final dashboardRemoteDataSourceProvider =
    Provider<DashboardRemoteDataSource>((ref) {
      return DashboardRemoteDataSource(ref.watch(dioProvider));
    });

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(
    remote: ref.watch(dashboardRemoteDataSourceProvider),
  );
});

class DashboardUseCases {
  DashboardUseCases(this._ref);

  final Ref _ref;

  Future<Result<DashboardDto>> load(DashboardQuery query) {
    return _ref.read(dashboardRepositoryProvider).getDashboard(query);
  }
}

final dashboardUseCasesProvider = Provider<DashboardUseCases>(
  (ref) => DashboardUseCases(ref),
);
