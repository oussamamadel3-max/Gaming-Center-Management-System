// DTOs matching `Backend/Application/Dtos/Devices/*` and session helpers
// used by the devices feature (`FR-004`–`FR-008`, numeric enums).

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

enum DeviceStatus {
  available(1),
  busy(2),
  maintenance(3),
  disabled(4);

  const DeviceStatus(this.apiValue);
  final int apiValue;

  static DeviceStatus fromApi(dynamic raw) {
    final v = raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 0;
    return DeviceStatus.values.firstWhere(
      (e) => e.apiValue == v,
      orElse: () => DeviceStatus.available,
    );
  }

  String get labelAr => switch (this) {
    DeviceStatus.available => 'متاح',
    DeviceStatus.busy => 'مشغول',
    DeviceStatus.maintenance => 'صيانة',
    DeviceStatus.disabled => 'معطّل',
  };

  /// Manual status changes never include Busy (`BR-003` / `FR-007`).
  static const List<DeviceStatus> manualSelectable = [
    DeviceStatus.available,
    DeviceStatus.maintenance,
    DeviceStatus.disabled,
  ];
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

double _asMoney(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

DateTime _asUtc(dynamic v) {
  if (v is String && v.isNotEmpty) return DateTime.parse(v).toUtc();
  return DateTime.now().toUtc();
}

class DeviceDto {
  const DeviceDto({
    required this.id,
    required this.centerId,
    required this.name,
    required this.deviceType,
    required this.indicativeHourlyRate,
    required this.status,
    required this.createdAtUtc,
  });

  final String id;
  final String centerId;
  final String name;
  final DeviceType deviceType;
  final double indicativeHourlyRate;
  final DeviceStatus status;
  final DateTime createdAtUtc;

  factory DeviceDto.fromJson(Map<String, dynamic> json) {
    return DeviceDto(
      id: (json['id'] ?? '').toString(),
      centerId: (json['centerId'] ?? '').toString(),
      name: (json['name'] as String?) ?? '',
      deviceType: DeviceType.fromApi(json['deviceType']),
      indicativeHourlyRate: _asMoney(json['indicativeHourlyRate']),
      status: DeviceStatus.fromApi(json['status']),
      createdAtUtc: _asUtc(json['createdAtUtc']),
    );
  }
}

class CreateDeviceRequest {
  const CreateDeviceRequest({
    required this.name,
    required this.deviceType,
    required this.indicativeHourlyRate,
    this.status = DeviceStatus.available,
  });

  final String name;
  final DeviceType deviceType;
  final double indicativeHourlyRate;
  final DeviceStatus status;

  Map<String, dynamic> toJson() => {
    'name': name,
    'deviceType': deviceType.apiValue,
    'indicativeHourlyRate': indicativeHourlyRate,
    'status': status.apiValue,
  };
}

class UpdateDeviceRequest {
  const UpdateDeviceRequest({
    required this.name,
    required this.deviceType,
    required this.indicativeHourlyRate,
  });

  final String name;
  final DeviceType deviceType;
  final double indicativeHourlyRate;

  Map<String, dynamic> toJson() => {
    'name': name,
    'deviceType': deviceType.apiValue,
    'indicativeHourlyRate': indicativeHourlyRate,
  };
}

class ChangeDeviceStatusRequest {
  const ChangeDeviceStatusRequest({required this.status});

  final DeviceStatus status;

  Map<String, dynamic> toJson() => {'status': status.apiValue};
}

/// Active session row from `GET /api/Sessions/active` — used for Busy timers.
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

  /// Local UTC instant when [serverUtcNow] was received (`NFR-007`).
  final DateTime syncedAtLocalUtc;

  /// Elapsed at sync: `ServerUtcNow - StartTimeUtc`.
  Duration get elapsedAtSync => serverUtcNow.difference(startTimeUtc);

  /// Live elapsed: sync baseline + local time since sync.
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

/// Session history row from `GET /api/Sessions?deviceId=` (`FR-008`).
class DeviceSessionDto {
  const DeviceSessionDto({
    required this.id,
    required this.deviceId,
    required this.startTimeUtc,
    this.endTimeUtc,
    this.manualPlayCost,
    required this.status,
  });

  final String id;
  final String deviceId;
  final DateTime startTimeUtc;
  final DateTime? endTimeUtc;
  final double? manualPlayCost;
  final SessionStatus status;

  Duration? get duration => endTimeUtc?.difference(startTimeUtc);

  factory DeviceSessionDto.fromJson(Map<String, dynamic> json) {
    final rawCost = json['manualPlayCost'];
    return DeviceSessionDto(
      id: (json['id'] ?? '').toString(),
      deviceId: (json['deviceId'] ?? '').toString(),
      startTimeUtc: _asUtc(json['startTimeUtc']),
      endTimeUtc: json['endTimeUtc'] == null ? null : _asUtc(json['endTimeUtc']),
      manualPlayCost: rawCost == null ? null : _asMoney(rawCost),
      status: SessionStatus.fromApi(json['status']),
    );
  }
}

class DeviceFilter {
  const DeviceFilter({this.status, this.deviceType, this.search});

  final DeviceStatus? status;
  final DeviceType? deviceType;
  final String? search;

  Map<String, dynamic> toQuery() {
    final q = <String, dynamic>{};
    if (status != null) q['status'] = status!.apiValue;
    if (deviceType != null) q['deviceType'] = deviceType!.apiValue;
    final s = search?.trim();
    if (s != null && s.isNotEmpty) q['search'] = s;
    return q;
  }
}
