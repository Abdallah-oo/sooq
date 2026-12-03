import 'package:flutter/material.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/features/Orders/data/models/order_enums.dart';

/// Colors, icons and customer-facing copy for each order status.
/// Kept out of the enum so the data layer stays free of UI concerns.
extension OrderStatusStyle on OrderStatus {
  Color get color => switch (this) {
    OrderStatus.pending => Colors.orange,
    OrderStatus.confirmed => Colors.blue,
    OrderStatus.preparing => Colors.purple,
    OrderStatus.outForDelivery => Colors.teal,
    OrderStatus.delivered => AppColors.success,
    OrderStatus.cancelled => AppColors.error,
  };

  IconData get icon => switch (this) {
    OrderStatus.pending => Icons.receipt_long_rounded,
    OrderStatus.confirmed => Icons.check_circle_rounded,
    OrderStatus.preparing => Icons.inventory_2_rounded,
    OrderStatus.outForDelivery => Icons.delivery_dining_rounded,
    OrderStatus.delivered => Icons.task_alt_rounded,
    OrderStatus.cancelled => Icons.cancel_rounded,
  };

  String get heroTitle => switch (this) {
    OrderStatus.pending => 'Order received',
    OrderStatus.confirmed => 'Order confirmed',
    OrderStatus.preparing => 'Preparing your order',
    OrderStatus.outForDelivery => 'On the way',
    OrderStatus.delivered => 'Delivered',
    OrderStatus.cancelled => 'Order cancelled',
  };

  String get heroSubtitle => switch (this) {
    OrderStatus.pending => 'Waiting for the store to confirm your order',
    OrderStatus.confirmed => 'The store accepted your order',
    OrderStatus.preparing => 'Your groceries are being packed',
    OrderStatus.outForDelivery => 'Your order is on its way to you',
    OrderStatus.delivered => 'Enjoy your order!',
    OrderStatus.cancelled => 'This order was cancelled',
  };

  /// Position on the normal path (0 = received ... 4 = delivered); -1 when cancelled.
  int get stepIndex => switch (this) {
    OrderStatus.pending => 0,
    OrderStatus.confirmed => 1,
    OrderStatus.preparing => 2,
    OrderStatus.outForDelivery => 3,
    OrderStatus.delivered => 4,
    OrderStatus.cancelled => -1,
  };
}
