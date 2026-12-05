import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/core/network/paged_list.dart';
import 'package:app_core/features/sales/application/sale_providers.dart';
import 'package:app_core/features/sales/data/sale_repository.dart';
import 'package:app_core/features/sales/presentation/sales_history_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _PagedSaleRepository implements SaleRepository {
  @override
  Future<Result<PagedList<SaleDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    int page = 1,
    int pageSize = 20,
  }) async {
    final first = SaleDto(
      id: 'page-1',
      centerId: 'c1',
      saleNumber: 1,
      saleDateTimeUtc: DateTime.utc(2026, 12, 5, 10),
      totalAmount: 5,
    );
    final second = SaleDto(
      id: 'page-2',
      centerId: 'c1',
      saleNumber: 2,
      saleDateTimeUtc: DateTime.utc(2026, 12, 5, 9),
      totalAmount: 7,
    );
    final item = page == 1 ? first : second;
    return Success(
      PagedList(
        items: [item],
        page: page,
        pageSize: 1,
        totalCount: 2,
        totalPages: 2,
        hasNextPage: page < 2,
      ),
    );
  }

  @override
  Future<Result<SaleDto>> getById(String id) => throw UnimplementedError();

  @override
  Future<Result<SaleDto>> create(CreateSaleRequest request) =>
      throw UnimplementedError();

  @override
  Future<Result<List<ItemSuggestionDto>>> suggest(String prefix) =>
      throw UnimplementedError();

  @override
  Future<Result<List<ActiveSessionOption>>> listActiveSessions() =>
      throw UnimplementedError();
}

void main() {
  test('The second sales page is appended and the first page stays', () async {
    final container = ProviderContainer(
      overrides: [saleRepositoryProvider.overrideWithValue(_PagedSaleRepository())],
    );
    addTearDown(container.dispose);

    final controller = container.read(salesHistoryControllerProvider.notifier);
    await controller.load();
    expect(container.read(salesHistoryControllerProvider).sales.map((s) => s.id), ['page-1']);

    await controller.loadMore();
    expect(
      container.read(salesHistoryControllerProvider).sales.map((s) => s.id),
      ['page-1', 'page-2'],
    );
  });
}
