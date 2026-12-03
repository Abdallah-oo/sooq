import 'package:flutter/material.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/features/Orders/data/models/order_enums.dart';
import 'package:sooq/features/Orders/presentation/order_status_style.dart';

/// Five segments (received -> delivered) filled up to the current status.
/// Cancelled orders show nothing.
class OrderProgressBar extends StatelessWidget {
  const OrderProgressBar({super.key, required this.status, this.compact = false});

  final OrderStatus status;

  /// Thinner bar for list cards.
  final bool compact;

  static const int _segments = 5;

  @override
  Widget build(BuildContext context) {
    final current = status.stepIndex;
    if (current < 0) return const SizedBox.shrink();

    return Row(
      children: [
        for (var i = 0; i < _segments; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < _segments - 1 ? 4 : 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOut,
                height: compact ? 4 : 6,
                decoration: BoxDecoration(
                  color: i <= current ? status.color : AppColors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
