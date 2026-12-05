// DTOs matching `Backend/Application/Dtos/Dashboard/*` (`FR-026`).

double _asMoney(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

int _asInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? 0;
}

DateTime _asUtc(dynamic v) {
  if (v is String && v.isNotEmpty) return DateTime.parse(v).toUtc();
  return DateTime.now().toUtc();
}

enum DashboardPeriod {
  today,
  week,
  month,
  custom,
}

class DashboardDto {
  const DashboardDto({
    required this.serverUtcNow,
    required this.fromUtc,
    required this.toUtc,
    required this.availableDevices,
    required this.busyDevices,
    required this.maintenanceDevices,
    required this.disabledDevices,
    required this.activeSessions,
    required this.completedSessionsCount,
    required this.salesCount,
    required this.playRevenue,
    required this.salesRevenue,
    required this.purchases,
    required this.operationalExpenses,
    required this.totalRevenue,
    required this.totalExpenses,
    required this.netProfit,
  });

  final DateTime serverUtcNow;
  final DateTime fromUtc;
  final DateTime toUtc;
  final int availableDevices;
  final int busyDevices;
  final int maintenanceDevices;
  final int disabledDevices;
  final int activeSessions;
  final int completedSessionsCount;
  final int salesCount;
  final double playRevenue;
  final double salesRevenue;
  final double purchases;
  final double operationalExpenses;
  final double totalRevenue;
  final double totalExpenses;
  final double netProfit;

  factory DashboardDto.fromJson(Map<String, dynamic> json) {
    final play = _asMoney(json['playRevenue']);
    final sales = _asMoney(json['salesRevenue']);
    final purchases = _asMoney(json['purchases']);
    final ops = _asMoney(json['operationalExpenses']);
    final totalRevenue = json.containsKey('totalRevenue')
        ? _asMoney(json['totalRevenue'])
        : play + sales;
    final totalExpenses = json.containsKey('totalExpenses')
        ? _asMoney(json['totalExpenses'])
        : purchases + ops;
    final netProfit = json.containsKey('netProfit')
        ? _asMoney(json['netProfit'])
        : totalRevenue - totalExpenses;

    return DashboardDto(
      serverUtcNow: _asUtc(json['serverUtcNow']),
      fromUtc: _asUtc(json['fromUtc']),
      toUtc: _asUtc(json['toUtc']),
      availableDevices: _asInt(json['availableDevices']),
      busyDevices: _asInt(json['busyDevices']),
      maintenanceDevices: _asInt(json['maintenanceDevices']),
      disabledDevices: _asInt(json['disabledDevices']),
      activeSessions: _asInt(json['activeSessions']),
      completedSessionsCount: _asInt(json['completedSessionsCount']),
      salesCount: _asInt(json['salesCount']),
      playRevenue: play,
      salesRevenue: sales,
      purchases: purchases,
      operationalExpenses: ops,
      totalRevenue: totalRevenue,
      totalExpenses: totalExpenses,
      netProfit: netProfit,
    );
  }
}

class DashboardQuery {
  const DashboardQuery({this.fromUtc, this.toUtc});

  final DateTime? fromUtc;
  final DateTime? toUtc;

  Map<String, dynamic> toQuery() {
    if (fromUtc == null || toUtc == null) return const {};
    return {
      'fromUtc': fromUtc!.toUtc().toIso8601String(),
      'toUtc': toUtc!.toUtc().toIso8601String(),
    };
  }

  /// Matches server `Store:TimeZoneId` = Asia/Damascus (Syria, permanently UTC+3, all centers).
  static const Duration storeUtcOffset = Duration(hours: 3);

  static DashboardQuery forPeriod(DashboardPeriod period, {DateTime? now}) {
    final utcNow = (now ?? DateTime.now()).toUtc();
    // Week/month bounds follow the shared store calendar, not UTC midnight.
    final local = utcNow.add(storeUtcOffset);
    final startOfTodayUtc = DateTime.utc(local.year, local.month, local.day)
        .subtract(storeUtcOffset);
    switch (period) {
      case DashboardPeriod.today:
        // Empty query: the API applies StartOfStoreDayUtc for every center.
        return const DashboardQuery();
      case DashboardPeriod.week:
        return DashboardQuery(
          fromUtc: startOfTodayUtc.subtract(const Duration(days: 6)),
          toUtc: utcNow,
        );
      case DashboardPeriod.month:
        return DashboardQuery(
          fromUtc: DateTime.utc(local.year, local.month, 1).subtract(storeUtcOffset),
          toUtc: utcNow,
        );
      case DashboardPeriod.custom:
        return const DashboardQuery();
    }
  }
}
