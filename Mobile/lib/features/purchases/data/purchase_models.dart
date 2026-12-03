import '../../../shared/gaming_formatters.dart';

class PurchaseDto {
  const PurchaseDto({
    required this.id,
    required this.centerId,
    required this.itemName,
    required this.category,
    required this.totalPaidAmount,
    required this.purchaseDateTimeUtc,
    this.description,
  });
  final String id;
  final String centerId;
  final String itemName;
  final SaleItemCategory category;
  final double totalPaidAmount;
  final DateTime purchaseDateTimeUtc;
  final String? description;

  factory PurchaseDto.fromJson(Map<String, dynamic> json) => PurchaseDto(
    id: (json['id'] ?? '').toString(),
    centerId: (json['centerId'] ?? '').toString(),
    itemName: (json['itemName'] as String?) ?? '',
    category: SaleItemCategory.fromApi(json['category']),
    totalPaidAmount: asMoney(json['totalPaidAmount']),
    purchaseDateTimeUtc: asUtc(json['purchaseDateTimeUtc']),
    description: json['description'] as String?,
  );
}
