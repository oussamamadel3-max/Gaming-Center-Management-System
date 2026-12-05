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
import '../application/expense_providers.dart';

class ExpensesUiState {
  const ExpensesUiState({
    this.isLoading = true,
    this.items = const [],
    this.categoryFilter,
    this.errorMessage,
    this.formError,
    this.page = 1,
    this.hasNextPage = false,
    this.isLoadingMore = false,
  });

  final bool isLoading;
  final List<ExpenseDto> items;
  final ExpenseCategory? categoryFilter;
  final String? errorMessage;
  final String? formError;
  final int page;
  final bool hasNextPage;
  final bool isLoadingMore;
}

class ExpensesController extends Notifier<ExpensesUiState> {
  @override
  ExpensesUiState build() {
    Future.microtask(load);
    return const ExpensesUiState();
  }

  Future<void> load() async {
    final category = state.categoryFilter;
    state = ExpensesUiState(isLoading: true, categoryFilter: category);
    final to = DateTime.now().toUtc();
    final from = to.subtract(const Duration(days: 30));
    final result = await ref.read(expenseUseCasesProvider).list(
          fromUtc: from,
          toUtc: to,
          category: category,
          page: 1,
        );
    switch (result) {
      case Success(:final data):
        state = ExpensesUiState(
          isLoading: false,
          items: data.items,
          categoryFilter: category,
          page: data.page,
          hasNextPage: data.hasNextPage,
        );
      case Failure_(:final failure):
        state = ExpensesUiState(
          isLoading: false,
          categoryFilter: category,
          errorMessage: failure.message,
        );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasNextPage || state.isLoadingMore || state.isLoading) return;
    final previous = state;
    state = ExpensesUiState(
      isLoading: false,
      items: previous.items,
      categoryFilter: previous.categoryFilter,
      page: previous.page,
      hasNextPage: previous.hasNextPage,
      isLoadingMore: true,
    );
    final to = DateTime.now().toUtc();
    final from = to.subtract(const Duration(days: 30));
    final result = await ref.read(expenseUseCasesProvider).list(
          fromUtc: from,
          toUtc: to,
          category: previous.categoryFilter,
          page: previous.page + 1,
        );
    switch (result) {
      case Success(:final data):
        state = ExpensesUiState(
          isLoading: false,
          items: [...previous.items, ...data.items],
          categoryFilter: previous.categoryFilter,
          page: data.page,
          hasNextPage: data.hasNextPage,
        );
      case Failure_(:final failure):
        state = ExpensesUiState(
          isLoading: false,
          items: previous.items,
          categoryFilter: previous.categoryFilter,
          page: previous.page,
          hasNextPage: previous.hasNextPage,
          errorMessage: failure.message,
        );
    }
  }

  void setCategory(ExpenseCategory? c) {
    state = ExpensesUiState(isLoading: false, items: state.items, categoryFilter: c);
    load();
  }

  Future<bool> create({
    required ExpenseCategory category,
    required double amount,
    String? description,
  }) async {
    if (amount <= 0) {
      state = ExpensesUiState(
        isLoading: false,
        items: state.items,
        categoryFilter: state.categoryFilter,
        page: state.page,
        hasNextPage: state.hasNextPage,
        formError: 'المبلغ يجب أن يكون أكبر من صفر',
      );
      return false;
    }
    final result = await ref
        .read(expenseUseCasesProvider)
        .create(
          category: category,
          amount: amount,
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
        state = ExpensesUiState(
          isLoading: false,
          items: state.items,
          categoryFilter: state.categoryFilter,
          page: state.page,
          hasNextPage: state.hasNextPage,
          formError: msg,
        );
        return false;
    }
  }
}

final expensesControllerProvider =
    NotifierProvider<ExpensesController, ExpensesUiState>(
      ExpensesController.new,
    );

/// Shows the "تسجيل مصروف تشغيلي" add-expense bottom sheet. Extracted as a
/// top-level function (`TASK-031`) so the unified Purchases+Expenses screen
/// can reuse it without duplicating the form.
Future<void> showAddExpenseSheet(BuildContext context, WidgetRef ref) async {
  final amount = TextEditingController();
    final desc = TextEditingController();
    var category = ExpenseCategory.other;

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
                'تسجيل مصروف تشغيلي',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ExpenseCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'التصنيف'),
                items: ExpenseCategory.values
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
                      .read(expensesControllerProvider.notifier)
                      .create(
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
                    final err = ref.read(expensesControllerProvider).formError;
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
  amount.dispose();
  desc.dispose();
}

class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key});

  static Widget builder(BuildContext context, GoRouterState state) =>
      const ExpensesScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expensesControllerProvider);
    final controller = ref.read(expensesControllerProvider.notifier);
    listenForDataRevision(ref, () => controller.load());
    final fmt = DateFormat('yyyy-MM-dd HH:mm', 'en');

    return Scaffold(
      appBar: AppBar(title: const Text('المصاريف التشغيلية')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddExpenseSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('مصروف جديد'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('الكل'),
                  selected: state.categoryFilter == null,
                  onSelected: (_) => controller.setCategory(null),
                ),
                const SizedBox(width: 8),
                ...ExpenseCategory.values.map(
                  (c) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      label: Text(c.labelAr),
                      selected: state.categoryFilter == c,
                      onSelected: (sel) =>
                          controller.setCategory(sel ? c : null),
                    ),
                  ),
                ),
              ],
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
                : state.items.isEmpty
                ? MyEmptyState(
                    type: MyEmptyType.empty,
                    title: 'لا مصاريف',
                    primaryActionLabel: 'مصروف جديد',
                    onPrimaryAction: () => showAddExpenseSheet(context, ref),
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
                      itemCount: state.items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final e = state.items[i];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          title: Text(e.category.labelAr),
                          subtitle: Text(
                            fmt.format(e.expenseDateTimeUtc.toLocal()),
                          ),
                          trailing: Text(
                            GamingFormatters.money(e.amount),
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
