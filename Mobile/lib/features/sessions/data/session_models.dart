// DTOs for `/api/Sessions*` and linked sales on session detail (`FR-009`–`FR-011`).

enum DeviceType {
  playStation(1),
  pc(2);

  const DeviceType(this.apiValue);
  final int apiValue;

  static DeviceType fromApi(dynamic raw) {
    final v = raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 0;
    return DeviceType.values.firstWhere(
      (e) => e.apiValue == v,
      orElse: () => DeviceType.playStation,
    );
  }

  String get labelAr => switch (this) {
    DeviceType.playStation => 'PlayStation',
    DeviceType.pc => 'PC',
  };
}

enum SessionStatus {
  active(1),
  completed(2);

  const SessionStatus(this.apiValue);
  final int apiValue;

  static SessionStatus fromApi(dynamic raw) {
    final v = raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 0;
    return SessionStatus.values.firstWhere(
      (e) => e.apiValue == v,
      orElse: () => SessionStatus.completed,
    );
  }

  String get labelAr => switch (this) {
    SessionStatus.active => 'نشطة',
    SessionStatus.completed => 'مكتملة',
  };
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
    final v = raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 0;
    return SaleItemCategory.values.firstWhere(
      (e) => e.apiValue == v,
      orElse: () => SaleItemCategory.other,
    );
  }
}

double _asMoney(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

DateTime _asUtc(dynamic v) {
  if (v is String && v.isNotEmpty) return DateTime.parse(v).toUtc();
  return DateTime.now().toUtc();
}

/// `POST /api/Sessions/start/{deviceId}` response.
class StartSessionResponse {
  const StartSessionResponse({
    required this.sessionId,
    required this.deviceId,
    required this.deviceName,
    required this.startTimeUtc,
    required this.serverUtcNow,
    required this.indicativeHourlyRate,
  });

  final String sessionId;
  final String deviceId;
  final String deviceName;
  final DateTime startTimeUtc;
  final DateTime serverUtcNow;
  final double indicativeHourlyRate;

  factory StartSessionResponse.fromJson(Map<String, dynamic> json) {
    return StartSessionResponse(
      sessionId: (json['sessionId'] ?? '').toString(),
      deviceId: (json['deviceId'] ?? '').toString(),
      deviceName: (json['deviceName'] as String?) ?? '',
      startTimeUtc: _asUtc(json['startTimeUtc']),
      serverUtcNow: _asUtc(json['serverUtcNow']),
      indicativeHourlyRate: _asMoney(json['indicativeHourlyRate']),
    );
  }

  ActiveSessionDto toActiveSession({DeviceType deviceType = DeviceType.playStation}) {
    return ActiveSessionDto(
      sessionId: sessionId,
      deviceId: deviceId,
      deviceName: deviceName,
      deviceType: deviceType,
      startTimeUtc: startTimeUtc,
      serverUtcNow: serverUtcNow,
      indicativeHourlyRate: indicativeHourlyRate,
    );
  }
}

class EndSessionRequest {
  const EndSessionRequest({required this.manualPlayCost});

  final double manualPlayCost;

  Map<String, dynamic> toJson() => {'manualPlayCost': manualPlayCost};
}

/// Row from `GET /api/Sessions/active` — live timer baseline (`NFR-007`).
class ActiveSessionDto {
  ActiveSessionDto({
    required this.sessionId,
    required this.deviceId,
    required this.deviceName,
    required this.deviceType,
    required this.startTimeUtc,
    required this.serverUtcNow,
    required this.indicativeHourlyRate,
    DateTime? syncedAtLocalUtc,
  }) : syncedAtLocalUtc = syncedAtLocalUtc ?? DateTime.now().toUtc();

  final String sessionId;
  final String deviceId;
  final String deviceName;
  final DeviceType deviceType;
  final DateTime startTimeUtc;
  final DateTime serverUtcNow;
  final double indicativeHourlyRate;
  final DateTime syncedAtLocalUtc;

  Duration get elapsedAtSync => serverUtcNow.difference(startTimeUtc);

  Duration elapsedAt(DateTime localUtcNow) =>
      elapsedAtSync + localUtcNow.difference(syncedAtLocalUtc);

  factory ActiveSessionDto.fromJson(Map<String, dynamic> json) {
    return ActiveSessionDto(
      sessionId: (json['sessionId'] ?? '').toString(),
      deviceId: (json['deviceId'] ?? '').toString(),
      deviceName: (json['deviceName'] as String?) ?? '',
      deviceType: DeviceType.fromApi(json['deviceType']),
      startTimeUtc: _asUtc(json['startTimeUtc']),
      serverUtcNow: _asUtc(json['serverUtcNow']),
      indicativeHourlyRate: _asMoney(json['indicativeHourlyRate']),
    );
  }
}

/// Full session from `GET /api/Sessions/{id}` or `POST .../end`.
class GamingSessionDto {
  const GamingSessionDto({
    required this.id,
    required this.centerId,
    required this.deviceId,
    required this.deviceName,
    required this.deviceType,
    required this.startTimeUtc,
    this.endTimeUtc,
    this.manualPlayCost,
    required this.status,
  });

  final String id;
  final String centerId;
  final String deviceId;
  final String deviceName;
  final DeviceType deviceType;
  final DateTime startTimeUtc;
  final DateTime? endTimeUtc;
  final double? manualPlayCost;
  final SessionStatus status;

  Duration? get duration => endTimeUtc?.difference(startTimeUtc);

  factory GamingSessionDto.fromJson(Map<String, dynamic> json) {
    final rawCost = json['manualPlayCost'];
    return GamingSessionDto(
      id: (json['id'] ?? '').toString(),
      centerId: (json['centerId'] ?? '').toString(),
      deviceId: (json['deviceId'] ?? '').toString(),
      deviceName: (json['deviceName'] as String?) ?? '',
      deviceType: DeviceType.fromApi(json['deviceType']),
      startTimeUtc: _asUtc(json['startTimeUtc']),
      endTimeUtc:
          json['endTimeUtc'] == null ? null : _asUtc(json['endTimeUtc']),
      manualPlayCost: rawCost == null ? null : _asMoney(rawCost),
      status: SessionStatus.fromApi(json['status']),
    );
  }
}

class SaleItemDto {
  const SaleItemDto({
    required this.id,
    required this.itemName,
    required this.category,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  final String id;
  final String itemName;
  final SaleItemCategory category;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  factory SaleItemDto.fromJson(Map<String, dynamic> json) {
    return SaleItemDto(
      id: (json['id'] ?? '').toString(),
      itemName: (json['itemName'] as String?) ?? '',
      category: SaleItemCategory.fromApi(json['category']),
      quantity: json['quantity'] is int
          ? json['quantity'] as int
          : int.tryParse(json['quantity']?.toString() ?? '') ?? 0,
      unitPrice: _asMoney(json['unitPrice']),
      lineTotal: _asMoney(json['lineTotal']),
    );
  }
}

class SaleDto {
  const SaleDto({
    required this.id,
    required this.centerId,
    required this.saleNumber,
    this.gamingSessionId,
    required this.saleDateTimeUtc,
    required this.totalAmount,
    this.items = const [],
  });

  final String id;
  final String centerId;
  final int saleNumber;
  final String? gamingSessionId;
  final DateTime saleDateTimeUtc;
  final double totalAmount;
  final List<SaleItemDto> items;

  factory SaleDto.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map((e) => SaleItemDto.fromJson(e.cast<String, dynamic>()))
              .toList()
        : const <SaleItemDto>[];
    final sessionRaw = json['gamingSessionId'];
    return SaleDto(
      id: (json['id'] ?? '').toString(),
      centerId: (json['centerId'] ?? '').toString(),
      saleNumber: json['saleNumber'] is int
          ? json['saleNumber'] as int
          : int.tryParse(json['saleNumber']?.toString() ?? '') ?? 0,
      gamingSessionId: sessionRaw?.toString(),
      saleDateTimeUtc: _asUtc(json['saleDateTimeUtc']),
      totalAmount: _asMoney(json['totalAmount']),
      items: items,
    );
  }
}