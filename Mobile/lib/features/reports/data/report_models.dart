import '../../../shared/gaming_formatters.dart';

enum ReportKind { sessions, sales, outgoings, profit }

extension ReportKindX on ReportKind {
  String get labelAr => switch (this) {
    ReportKind.sessions => 'تقرير الجلسات',
    ReportKind.sales => 'تقرير المبيعات',
    ReportKind.outgoings => 'المشتريات والمصاريف',
    ReportKind.profit => 'صافي الربح',
  };
}

class SessionReportDto {
  const SessionReportDto({
    required this.sessionCount,
    required this.totalPlayRevenue,
    required this.byDevice,
  });

  final int sessionCount;
  final double totalPlayRevenue;
  final List<({String deviceName, int count, double revenue})> byDevice;

  factory SessionReportDto.fromJson(Map<String, dynamic> json) {
    final raw = json['byDevice'];
    return SessionReportDto(
      sessionCount: asInt(json['sessionCount']),
      totalPlayRevenue: asMoney(json['totalPlayRevenue']),
      byDevice: raw is List
          ? raw.whereType<Map>().map((e) {
              final m = e.cast<String, dynamic>();
              return (
                deviceName: (m['deviceName'] as String?) ?? '',
                count: asInt(m['sessionCount']),
                revenue: asMoney(m['revenue']),
              );
            }).toList()
          : const [],
    );
  }
}

class SalesReportDto {
  const SalesReportDto({
    required this.totalSales,
    required this.sessionLinkedSales,
    required this.independentSales,
    required this.byCategory,
  });

  final double totalSales;
  final double sessionLinkedSales;
  final double independentSales;
  final List<({String category, double amount})> byCategory;

  factory SalesReportDto.fromJson(Map<String, dynamic> json) {
    final raw = json['byCategory'];
    return SalesReportDto(
      totalSales: asMoney(json['totalSales']),
      sessionLinkedSales: asMoney(json['sessionLinkedSales']),
      independentSales: asMoney(json['independentSales']),
      byCategory: raw is List
          ? raw.whereType<Map>().map((e) {
              final m = e.cast<String, dynamic>();
              return (
                category: SaleItemCategory.fromApi(m['category']).labelAr,
                amount: asMoney(m['totalAmount']),
              );
            }).toList()
          : const [],
    );
  }
}

class OutgoingsReportDto {
  const OutgoingsReportDto({
    required this.totalPurchases,
    required this.totalExpenses,
    required this.totalOutgoings,
  });

  final double totalPurchases;
  final double totalExpenses;
  final double totalOutgoings;

  factory OutgoingsReportDto.fromJson(Map<String, dynamic> json) {
    final purchases = asMoney(json['totalPurchases']);
    final expenses = asMoney(json['totalExpenses']);
    return OutgoingsReportDto(
      totalPurchases: purchases,
      totalExpenses: expenses,
      totalOutgoings: json.containsKey('totalOutgoings')
          ? asMoney(json['totalOutgoings'])
          : purchases + expenses,
    );
  }
}

class ProfitReportDto {
  const ProfitReportDto({
    required this.playRevenue,
    required this.salesRevenue,
    required this.totalIncome,
    required this.totalPurchases,
    required this.totalExpenses,
    required this.totalOutgoings,
    required this.netProfit,
  });

  final double playRevenue;
  final double salesRevenue;
  final double totalIncome;
  final double totalPurchases;
  final double totalExpenses;
  final double totalOutgoings;
  final double netProfit;

  factory ProfitReportDto.fromJson(Map<String, dynamic> json) {
    final play = asMoney(json['playRevenue']);
    final sales = asMoney(json['salesRevenue']);
    final purchases = asMoney(json['totalPurchases']);
    final expenses = asMoney(json['totalExpenses']);
    final income = json.containsKey('totalIncome')
        ? asMoney(json['totalIncome'])
        : play + sales;
    final out = json.containsKey('totalOutgoings')
        ? asMoney(json['totalOutgoings'])
        : purchases + expenses;
    return ProfitReportDto(
      playRevenue: play,
      salesRevenue: sales,
      totalIncome: income,
      totalPurchases: purchases,
      totalExpenses: expenses,
      totalOutgoings: out,
      netProfit: json.containsKey('netProfit')
          ? asMoney(json['netProfit'])
          : income - out,
    );
  }
}
