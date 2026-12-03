import 'package:intl/intl.dart';

/// Shared USD / duration / period helpers for Gaming feature screens (`NFR-012`).
abstract final class GamingFormatters {
  GamingFormatters._();

  static final usd = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
    decimalDigits: 2,
  );

  static String money(double amount) => usd.format(amount);

  static String elapsed(Duration d) {
    final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }

  static DateTime startOfTodayUtc([DateTime? now]) {
    final n = (now ?? DateTime.now()).toUtc();
    return DateTime.utc(n.year, n.month, n.day);
  }
}

enum ReportPeriod { today, week, month, custom }

extension ReportPeriodX on ReportPeriod {
  String get labelAr => switch (this) {
    ReportPeriod.today => 'اليوم',
    ReportPeriod.week => 'الأسبوع',
    ReportPeriod.month => 'الشهر',
    ReportPeriod.custom => 'مخصص',
  };

  /// Inclusive UTC range. For [ReportPeriod.today] returns nulls so callers
  /// can omit query params when the backend defaults to today.
  ({DateTime? from, DateTime? to}) rangeUtc({DateTime? now}) {
    final n = (now ?? DateTime.now()).toUtc();
    final start = GamingFormatters.startOfTodayUtc(n);
    switch (this) {
      case ReportPeriod.today:
        return (from: null, to: null);
      case ReportPeriod.week:
        return (from: start.subtract(const Duration(days: 6)), to: n);
      case ReportPeriod.month:
        return (from: DateTime.utc(n.year, n.month, 1), to: n);
      case ReportPeriod.custom:
        return (from: null, to: null);
    }
  }

  /// Always returns concrete bounds (required by Reports endpoints).
  ({DateTime from, DateTime to}) requiredRangeUtc({DateTime? now}) {
    final n = (now ?? DateTime.now()).toUtc();
    final start = GamingFormatters.startOfTodayUtc(n);
    switch (this) {
      case ReportPeriod.today:
        return (from: start, to: n);
      case ReportPeriod.week:
        return (from: start.subtract(const Duration(days: 6)), to: n);
      case ReportPeriod.month:
        return (from: DateTime.utc(n.year, n.month, 1), to: n);
      case ReportPeriod.custom:
        return (from: start, to: n);
    }
  }
}

double asMoney(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

int asInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? 0;
}

DateTime asUtc(dynamic v) {
  if (v is String && v.isNotEmpty) return DateTime.parse(v).toUtc();
  return DateTime.now().toUtc();
}

enum SaleItemCategory {
  coldDrinks(1),
  hotDrinks(2),
  food(3),
  snacks(4),
  other(5);

  const SaleItemCategory(this.apiValue);
  final int apiValue;

  static SaleItemCategory fromApi(dynamic raw) {
    final v = raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 5;
    return SaleItemCategory.values.firstWhere(
      (e) => e.apiValue == v,
      orElse: () => SaleItemCategory.other,
    );
  }

  String get labelAr => switch (this) {
    SaleItemCategory.coldDrinks => 'مشروبات باردة',
    SaleItemCategory.hotDrinks => 'مشروبات ساخنة',
    SaleItemCategory.food => 'أطعمة',
    SaleItemCategory.snacks => 'وجبات خفيفة',
    SaleItemCategory.other => 'أخرى',
  };
}

enum ExpenseCategory {
  electricity(1),
  internet(2),
  rent(3),
  maintenance(4),
  other(5);

  const ExpenseCategory(this.apiValue);
  final int apiValue;

  static ExpenseCategory fromApi(dynamic raw) {
    final v = raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 5;
    return ExpenseCategory.values.firstWhere(
      (e) => e.apiValue == v,
      orElse: () => ExpenseCategory.other,
    );
  }

  String get labelAr => switch (this) {
    ExpenseCategory.electricity => 'كهرباء',
    ExpenseCategory.internet => 'إنترنت',
    ExpenseCategory.rent => 'إيجار',
    ExpenseCategory.maintenance => 'صيانة',
    ExpenseCategory.other => 'أخرى',
  };
}
