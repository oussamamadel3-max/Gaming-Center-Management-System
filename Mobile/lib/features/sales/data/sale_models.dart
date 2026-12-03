import 'package:app_core/shared/gaming_formatters.dart';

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

  factory SaleItemDto.fromJson(Map<String, dynamic> json) => SaleItemDto(
        id: (json['id'] ?? '').toString(),
        itemName: (json['itemName'] as String?) ?? '',
        category: SaleItemCategory.fromApi(json['category']),
        quantity: asInt(json['quantity']),
        unitPrice: asMoney(json['unitPrice']),
        lineTotal: asMoney(json['lineTotal']),
      );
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
    return SaleDto(
      id: (json['id'] ?? '').toString(),
      centerId: (json['centerId'] ?? '').toString(),
      saleNumber: asInt(json['saleNumber']),
      gamingSessionId: json['gamingSessionId']?.toString(),
      saleDateTimeUtc: asUtc(json['saleDateTimeUtc']),
      totalAmount: asMoney(json['totalAmount']),
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((e) => SaleItemDto.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [],
    );
  }
}

class SaleItemRequest {
  SaleItemRequest({
    this.itemName = '',
    this.category = SaleItemCategory.other,
    this.quantity = 1,
    this.unitPrice = 0,
  });

  String itemName;
  SaleItemCategory category;
  int quantity;
  double unitPrice;

  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
        'itemName': itemName.trim(),
        'category': category.apiValue,
        'quantity': quantity,
        'unitPrice': unitPrice,
      };
}

class CreateSaleRequest {
  CreateSaleRequest({this.gamingSessionId, required this.items});

  final String? gamingSessionId;
  final List<SaleItemRequest> items;

  Map<String, dynamic> toJson() {
    final body = <String, dynamic>{
      'items': items.map((e) => e.toJson()).toList(),
    };
    final sessionId = gamingSessionId?.trim();
    if (sessionId != null && sessionId.isNotEmpty) {
      body['gamingSessionId'] = sessionId;
    }
    return body;
  }
}

class ItemSuggestionDto {
  const ItemSuggestionDto({required this.itemName, required this.category});

  final String itemName;
  final SaleItemCategory category;

  factory ItemSuggestionDto.fromJson(Map<String, dynamic> json) =>
      ItemSuggestionDto(
        itemName: (json['itemName'] as String?) ?? '',
        category: SaleItemCategory.fromApi(json['category']),
      );
}

/// Lightweight row from `GET /api/Sessions/active` for sale form linking.
class ActiveSessionOption {
  const ActiveSessionOption({
    required this.sessionId,
    required this.deviceName,
  });

  final String sessionId;
  final String deviceName;

  factory ActiveSessionOption.fromJson(Map<String, dynamic> json) =>
      ActiveSessionOption(
        sessionId: (json['sessionId'] ?? '').toString(),
        deviceName: (json['deviceName'] as String?) ?? '',
      );
}