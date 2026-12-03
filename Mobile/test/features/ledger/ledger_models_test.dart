import 'package:app_core/features/ledger/data/ledger_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('LedgerDto recomputes income/outgoings/net when omitted', () {
    final dto = LedgerDto.fromJson({
      'entries': [],
      'totalPlaySessionIncome': 40,
      'totalSalesIncome': 10,
      'totalPurchases': 5,
      'totalOperationalExpenses': 3,
    });

    expect(dto.totalIncome, 50);
    expect(dto.totalOutgoings, 8);
    expect(dto.netProfit, 42);
  });
}
