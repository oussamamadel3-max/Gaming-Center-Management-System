import '../../../shared/gaming_formatters.dart';

enum LedgerTransactionType {
  playSessionIncome(1),
  salesIncome(2),
  purchase(3),
  operationalExpense(4);

  const LedgerTransactionType(this.apiValue);
  final int apiValue;

  static LedgerTransactionType fromApi(dynamic raw) {
    final v = raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 1;
    return LedgerTransactionType.values.firstWhere(
      (e) => e.apiValue == v,
      orElse: () => LedgerTransactionType.playSessionIncome,
    );
  }

  String get labelAr => switch (this) {
    LedgerTransactionType.playSessionIncome => 'إيراد لعب',
    LedgerTransactionType.salesIncome => 'إيراد مبيعات',
    LedgerTransactionType.purchase => 'مشتريات',
    LedgerTransactionType.operationalExpense => 'مصاريف تشغيلية',
  };
}

class LedgerEntryDto {
  const LedgerEntryDto({
    required this.id,
    required this.dateUtc,
    required this.type,
    required this.amount,
    required this.description,
  });

  final String id;
  final DateTime dateUtc;
  final LedgerTransactionType type;
  final double amount;
  final String description;

  factory LedgerEntryDto.fromJson(Map<String, dynamic> json) => LedgerEntryDto(
    id: (json['id'] ?? '').toString(),
    dateUtc: asUtc(json['dateUtc']),
    type: LedgerTransactionType.fromApi(json['type']),
    amount: asMoney(json['amount']),
    description: (json['description'] as String?) ?? '',
  );
}

class LedgerDto {
  const LedgerDto({
    required this.entries,
    required this.totalPlaySessionIncome,
    required this.totalSalesIncome,
    required this.totalPurchases,
    required this.totalOperationalExpenses,
    required this.totalIncome,
    required this.totalOutgoings,
    required this.netProfit,
  });

  final List<LedgerEntryDto> entries;
  final double totalPlaySessionIncome;
  final double totalSalesIncome;
  final double totalPurchases;
  final double totalOperationalExpenses;
  final double totalIncome;
  final double totalOutgoings;
  final double netProfit;

  factory LedgerDto.fromJson(Map<String, dynamic> json) {
    final play = asMoney(json['totalPlaySessionIncome']);
    final sales = asMoney(json['totalSalesIncome']);
    final purchases = asMoney(json['totalPurchases']);
    final ops = asMoney(json['totalOperationalExpenses']);
    final income = json.containsKey('totalIncome')
        ? asMoney(json['totalIncome'])
        : play + sales;
    final out = json.containsKey('totalOutgoings')
        ? asMoney(json['totalOutgoings'])
        : purchases + ops;
    final net = json.containsKey('netProfit')
        ? asMoney(json['netProfit'])
        : income - out;
    final raw = json['entries'];
    return LedgerDto(
      entries: raw is List
          ? raw
                .whereType<Map>()
                .map((e) => LedgerEntryDto.fromJson(e.cast<String, dynamic>()))
                .toList()
          : const [],
      totalPlaySessionIncome: play,
      totalSalesIncome: sales,
      totalPurchases: purchases,
      totalOperationalExpenses: ops,
      totalIncome: income,
      totalOutgoings: out,
      netProfit: net,
    );
  }
}
