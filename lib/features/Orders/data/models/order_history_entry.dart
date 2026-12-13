import 'package:sooq/features/Orders/data/models/order_enums.dart';

 class OrderHistoryEntry {
  const OrderHistoryEntry({required this.toStatus, required this.createdAt});

  final OrderStatus toStatus;
  final DateTime createdAt;

  factory OrderHistoryEntry.fromJson(Map<String, dynamic> json) {
    return OrderHistoryEntry(
      toStatus: OrderStatus.fromDb(json['to_status'] as String?),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
