import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/failures/failure.dart';
import '../../../core/errors/result/result.dart';
import '../../../core/widgets/my_empty_state.dart';
import '../../../shared/gaming_formatters.dart';
import '../../../core/sync/data_revision.dart';
import '../application/purchase_providers.dart';

class PurchasesUiState {
  const PurchasesUiState({
    this.isLoading = true,
    this.items = const [],
    this.search = '',
    this.errorMessage,
    this.formError,
    this.page = 1,
    this.hasNextPage = false,
    this.isLoadingMore = false,
  });

  final bool isLoading;
  final List<PurchaseDto> items;
  final String search;
  final String? errorMessage;
  final String? formError;
  final int page;
  final bool hasNextPage;
  final bool isLoadingMore;

  List<PurchaseDto> get filtered {
    final q = search.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((p) => p.itemName.toLowerCase().contains(q)).toList();
  }
}

class PurchasesController extends Notifier<PurchasesUiState> {
  @override
  PurchasesUiState build() {
    Future.microtask(load);
    return const PurchasesUiState();
  }

  Future<void> load() async {
    final search = state.search;
    state = PurchasesUiState(isLoading: true, search: search);
    final to = DateTime.now().toUtc();
    final from = to.subtract(const Duration(days: 30));
    final result = await ref
        .read(purchaseUseCasesProvider)
        .list(fromUtc: from, toUtc: to, page: 1);
    switch (result) {
      case Success(:final data):
        state = PurchasesUiState(
          isLoading: false,
          items: data.items,
          search: search,
          page: data.page,
          hasNextPage: data.hasNextPage,
        );
      case Failure_(:final failure):
        state = PurchasesUiState(
          isLoading: false,
          search: search,
          errorMessage: failure.message,
        );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasNextPage || state.isLoadingMore || state.isLoading) return;
    final previous = state;
    state = PurchasesUiState(
      isLoading: false,
      items: previous.items,
      search: previous.search,
      page: previous.page,
      hasNextPage: previous.hasNextPage,
      isLoadingMore: true,
    );
    final to = DateTime.now().toUtc();
    final from = to.subtract(const Duration(days: 30));
    final result = await ref.read(purchaseUseCasesProvider).list(
          fromUtc: from,
          toUtc: to,
          page: previous.page + 1,
        );
    switch (result) {
      case Success(:final data):
        state = PurchasesUiState(
          isLoading: false,
          items: [...previous.items, ...data.items],
          search: previous.search,
          page: data.page,
          hasNextPage: data.hasNextPage,
        );
      case Failure_(:final failure):
        state = PurchasesUiState(
          isLoading: false,
          items: previous.items,
          search: previous.search,
          page: previous.page,
          hasNextPage: previous.hasNextPage,
          errorMessage: failure.message,
        );
    }
  }

  void setSearch(String v) => state = PurchasesUiState(
    isLoading: false,
    items: state.items,
    search: v,
    page: state.page,
    hasNextPage: state.hasNextPage,
  );

  Future<bool> create({
    required String name,
    required SaleItemCategory category,
    required double amount,
    String? description,
  }) async {
    if (name.trim().isEmpty) {
      state = PurchasesUiState(
        isLoading: false,
        items: state.items,
        search: state.search,
        page: state.page,
        hasNextPage: state.hasNextPage,
        formError: 'اسم المادة إلزامي',
      );
      return false;
    }
    if (amount <= 0) {
      state = PurchasesUiState(
        isLoading: false,
        items: state.items,
        search: state.search,
        page: state.page,
        hasNextPage: state.hasNextPage,
        formError: 'المبلغ يجب أن يكون أكبر من صفر',
      );
      return false;
    }
    final result = await ref
        .read(purchaseUseCasesProvider)
        .create(
          itemName: name.trim(),
          category: category,
          totalPaidAmount: amount,
          description: description,
        );
    switch (result) {
      case Success():
        ref.read(dataRevisionProvider.notifier).bump();
        await load();
        return true;
      case Failure_(:final failure):
        final msg = failure is ValidationFailure
            ? (failure.errors.values.expand((e) => e).firstOrNull ??
                  failure.message)
            : failure.message;
        state = PurchasesUiState(
          isLoading: false,
          items: state.items,
          search: state.search,
          page: state.page,
          hasNextPage: state.hasNextPage,
          formError: msg,
        );
        return false;
    }
  }
}

final purchasesControllerProvider =
    NotifierProvider<PurchasesController, PurchasesUiState>(
      PurchasesController.new,
    );

/// Shows the "تسجيل مشتريات" add-purchase bottom sheet. Extracted as a
/// top-level function (`TASK-031`) so the unified Purchases+Expenses screen
/// can reuse it without duplicating the form.
Future<void> showAddPurchaseSheet(BuildContext context, WidgetRef ref) async {
  final name = TextEditingController();
    final amount = TextEditingController();
    final desc = TextEditingController();
    var category = SaleItemCategory.other;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 8,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'تسجيل مشتريات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'اسم المادة'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<SaleItemCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'التصنيف'),
                items: SaleItemCategory.values
                    .map(
                      (c) =>
                          DropdownMenuItem(value: c, child: Text(c.labelAr)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setLocal(() => category = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'المبلغ (USD)',
                  prefixText: '\$ ',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: desc,
                decoration: const InputDecoration(labelText: 'وصف (اختياري)'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final ok = await ref
                      .read(purchasesControllerProvider.notifier)
                      .create(
                        name: name.text,
                        category: category,
                        amount:
                            double.tryParse(amount.text.replaceAll(',', '')) ??
                            0,
                        description: desc.text.trim().isEmpty
                            ? null
                            : desc.text.trim(),
                      );
                  if (ok && ctx.mounted) Navigator.pop(ctx);
                  if (!ok && ctx.mounted) {
                    final err = ref.read(purchasesControllerProvider).formError;
                    if (err != null) {
                      ScaffoldMessenger.of(
                        ctx,
                      ).showSnackBar(SnackBar(content: Text(err)));
                    }
                  }
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  name.dispose();
  amount.dispose();
  desc.dispose();
}

class PurchasesScreen extends ConsumerWidget {
  const PurchasesScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const PurchasesScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(purchasesControllerProvider);
    final controller = ref.read(purchasesControllerProvider.notifier);
    listenForDataRevision(ref, () => controller.load());
    final fmt = DateFormat('yyyy-MM-dd HH:mm', 'en');

    return Scaffold(
      appBar: AppBar(title: const Text('المشتريات')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddPurchaseSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('شراء جديد'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: controller.setSearch,
              decoration: const InputDecoration(
                hintText: 'بحث باسم المادة',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.errorMessage != null && state.items.isEmpty
                ? MyEmptyState.error(
                    subtitle: state.errorMessage!,
                    onRetry: controller.load,
                    size: MyEmptySize.lg,
                  )
                : state.filtered.isEmpty
                ? MyEmptyState(
                    type: MyEmptyType.empty,
                    title: 'لا مشتريات',
                    primaryActionLabel: 'شراء جديد',
                    onPrimaryAction: () => showAddPurchaseSheet(context, ref),
                    size: MyEmptySize.lg,
                  )
                : RefreshIndicator(
                    onRefresh: controller.load,
                    child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.axis == Axis.vertical &&
                          notification.metrics.maxScrollExtent - notification.metrics.pixels <= 240) {
                        controller.loadMore();
                      }
                      return false;
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                      itemCount: state.filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final p = state.filtered[i];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          title: Text(p.itemName),
                          subtitle: Text(
                            '${p.category.labelAr} · ${fmt.format(p.purchaseDateTimeUtc.toLocal())}',
                          ),
                          trailing: Text(
                            GamingFormatters.money(p.totalPaidAmount),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        );
                      },
                    ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
