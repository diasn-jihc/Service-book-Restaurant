import 'food_order.dart';

class ShiftReconciliation {
  const ShiftReconciliation({
    required this.restaurantId,
    required this.serviceDate,
    required this.actualAmounts,
    required this.closedAt,
    required this.closedById,
  });

  final String restaurantId;
  final String serviceDate;
  final Map<PaymentMethod, int> actualAmounts;
  final DateTime closedAt;
  final String closedById;

  Map<String, dynamic> toJson() => {
        'restaurantId': restaurantId,
        'serviceDate': serviceDate,
        'actualAmounts': {
          for (final entry in actualAmounts.entries)
            entry.key.databaseValue: entry.value,
        },
        'closedAt': closedAt.toIso8601String(),
        'closedById': closedById,
      };

  factory ShiftReconciliation.fromJson(Map<String, dynamic> json) {
    final raw = Map<String, dynamic>.from(
      json['actualAmounts'] as Map? ?? const {},
    );
    final amounts = <PaymentMethod, int>{};
    for (final method in PaymentMethod.values) {
      final value = raw[method.databaseValue];
      if (value is int && value >= 0) amounts[method] = value;
    }
    return ShiftReconciliation(
      restaurantId: json['restaurantId'] as String,
      serviceDate: json['serviceDate'] as String,
      actualAmounts: amounts,
      closedAt: DateTime.parse(json['closedAt'] as String).toLocal(),
      closedById: json['closedById'] as String,
    );
  }
}
