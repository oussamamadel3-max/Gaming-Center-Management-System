import '../../../shared/gaming_formatters.dart';

class ExpenseDto {
  const ExpenseDto({
    required this.id,
    required this.centerId,
    required this.category,
    required this.amount,
    required this.expenseDateTimeUtc,
    this.description,
  });

  final String id;
  final String centerId;
  final ExpenseCategory category;
  final double amount;
  final DateTime expenseDateTimeUtc;
  final String? description;

  factory ExpenseDto.fromJson(Map<String, dynamic> json) => ExpenseDto(
    id: (json['id'] ?? '').toString(),
    centerId: (json['centerId'] ?? '').toString(),
    category: ExpenseCategory.fromApi(json['category']),
    amount: asMoney(json['amount']),
    expenseDateTimeUtc: asUtc(json['expenseDateTimeUtc']),
    description: json['description'] as String?,
  );
}
