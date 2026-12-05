// Regression test for DEF-13 ("Sales History screen shows 'no sales' after
// a successful sale, even after a manual refresh"), logged 2026-12-04.
//
// Root cause: `SalesHistoryUiState.fromUtc`/`toUtc` are captured ONCE, the
// first time the screen's provider builds (`DateTime.now().toUtc()` at that
// instant), and `load()`/`load(refresh: true)` — which is exactly what the
// refresh button and pull-to-refresh call — never advance that window. Any
// sale created after the controller's first build falls outside the frozen
// `toUtc` upper bound forever, regardless of how many times the user
// refreshes. Only the explicit "30 يوم" button (`setLast30Days`) or a custom
// range recomputed the window — a plain refresh did not.
import 'package:app_core/core/errors/result/result.dart';
import 'package:app_core/core/network/paged_list.dart';
import 'package:app_core/features/sales/application/sale_providers.dart';
import 'package:app_core/features/sales/data/sale_repository.dart';
import 'package:app_core/features/sales/presentation/sales_history_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSaleRepository implements SaleRepository {
  _FakeSaleRepository(this.allSales);
  final List<SaleDto> allSales;

  @override
  Future<Result<PagedList<SaleDto>>> list({
    DateTime? fromUtc,
    DateTime? toUtc,
    int page = 1,
    int pageSize = 20,
  }) async {
    final sales = allSales.where((s) {
      if (fromUtc != null && s.saleDateTimeUtc.isBefore(fromUtc)) return false;
      if (toUtc != null && s.saleDateTimeUtc.isAfter(toUtc)) return false;
      return true;
    }).toList();
    final start = (page - 1) * pageSize;
    final slice = start >= sales.length
        ? <SaleDto>[]
        : sales.skip(start).take(pageSize).toList();
    final totalPages = pageSize <= 0 ? 0 : (sales.length / pageSize).ceil();
    return Success(
      PagedList(
        items: slice,
        page: page,
        pageSize: pageSize,
        totalCount: sales.length,
        totalPages: totalPages,
        hasNextPage: page < totalPages,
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
  test(
    'A sale created after the screen was first opened appears after a plain refresh (DEF-13 regression)',
    () async {
      final repo = _FakeSaleRepository([]);

      final container = ProviderContainer(
        overrides: [saleRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // Building the provider stamps `toUtc` at "now" — simulating the user
      // opening the Sales History screen.
      container.read(salesHistoryControllerProvider);
      final controller = container.read(salesHistoryControllerProvider.notifier);
      await controller.load();

      // A new sale lands after the screen was opened (e.g. created from the
      // "بيع جديد" screen).
      await Future<void>.delayed(const Duration(milliseconds: 5));
      repo.allSales.add(
        SaleDto(
          id: 's2',
          centerId: 'c1',
          saleNumber: 2,
          saleDateTimeUtc: DateTime.now().toUtc(),
          totalAmount: 20,
        ),
      );

      // A plain refresh — exactly what the refresh button / pull-to-refresh
      // call in the real screen.
      await controller.load(refresh: true);
      final state = container.read(salesHistoryControllerProvider);

      expect(
        state.sales.any((s) => s.id == 's2'),
        isTrue,
        reason:
            'DEF-13: a plain refresh must include a sale created after the '
            'screen was first opened, by advancing the query window instead '
            'of reusing the window frozen at first build.',
      );
    },
  );

  test(
    'An explicit custom range is preserved across a plain refresh (no DEF-13 regression)',
    () async {
      final repo = _FakeSaleRepository([
        SaleDto(
          id: 'old',
          centerId: 'c1',
          saleNumber: 1,
          saleDateTimeUtc: DateTime.utc(2026, 1, 15),
          totalAmount: 10,
        ),
      ]);

      final container = ProviderContainer(
        overrides: [saleRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.read(salesHistoryControllerProvider);
      final controller = container.read(salesHistoryControllerProvider.notifier);
      await controller.load();

      await controller.setCustomRange(
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 31),
      );

      // A sale created "now" (outside the picked January range).
      repo.allSales.add(
        SaleDto(
          id: 'new',
          centerId: 'c1',
          saleNumber: 2,
          saleDateTimeUtc: DateTime.now().toUtc(),
          totalAmount: 20,
        ),
      );

      await controller.load(refresh: true);
      final state = container.read(salesHistoryControllerProvider);

      expect(state.sales.map((s) => s.id), ['old']);
      expect(
        state.sales.any((s) => s.id == 'new'),
        isFalse,
        reason:
            'A plain refresh must not silently widen an explicit custom '
            'range back to "last 30 days to now".',
      );
    },
  );
}
