import 'package:flutter/material.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/core/theme/app_text_styles.dart';
import 'package:sooq/core/utils/app_date.dart';
import 'package:sooq/features/Orders/data/models/order_enums.dart';
import 'package:sooq/features/Orders/data/models/order_model.dart';
import 'package:sooq/features/Orders/presentation/order_status_style.dart';

/// Timeline of the order built from its status history.
/// Steps not reached yet are greyed out; a cancelled order ends in a red step.
class OrderTrackingCard extends StatelessWidget {
  const OrderTrackingCard({super.key, required this.order});

  final OrderModel order;

  static const List<(OrderStatus, String)> _steps = [
    (OrderStatus.pending, 'Order placed'),
    (OrderStatus.confirmed, 'Order confirmed'),
    (OrderStatus.preparing, 'Preparing your order'),
    (OrderStatus.outForDelivery, 'Out for delivery'),
    (OrderStatus.delivered, 'Delivered'),
  ];

  /// Status -> when it was reached (null time = reached, time unknown).
  Map<OrderStatus, DateTime?> get _reached {
    final map = <OrderStatus, DateTime?>{};

    for (final entry in order.history) {
      map.putIfAbsent(entry.toStatus, () => entry.createdAt);
    }

    if (order.history.isEmpty) {
      // Old order without history rows: infer the steps from the current status.
      map[OrderStatus.pending] = order.createdAt;
      for (final (status, _) in _steps) {
        if (status.stepIndex > 0 && status.stepIndex <= order.status.stepIndex) {
          map[status] = null;
        }
      }
      if (order.status == OrderStatus.cancelled) map[OrderStatus.cancelled] = null;
    }

    map.putIfAbsent(OrderStatus.pending, () => order.createdAt);
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final reached = _reached;
    final isCancelled = order.status == OrderStatus.cancelled;

    final tiles = <_TileData>[
      for (final (status, label) in _steps)
        // A cancelled order shows only the steps it really went through.
        if (!isCancelled || reached.containsKey(status))
          _TileData(
            label: label,
            time: reached[status],
            color: status.color,
            state: reached.containsKey(status)
                ? (status == order.status ? _TileState.current : _TileState.done)
                : _TileState.upcoming,
          ),
      if (isCancelled)
        _TileData(
          label: 'Cancelled',
          time: reached[OrderStatus.cancelled],
          color: AppColors.error,
          state: _TileState.current,
        ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i++)
            _TimelineRow(data: tiles[i], isLast: i == tiles.length - 1),
        ],
      ),
    );
  }
}

enum _TileState { done, current, upcoming }

class _TileData {
  const _TileData({
    required this.label,
    required this.time,
    required this.color,
    required this.state,
  });

  final String label;
  final DateTime? time;
  final Color color;
  final _TileState state;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.data, required this.isLast});

  final _TileData data;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final isUpcoming = data.state == _TileState.upcoming;
    final isCurrent = data.state == _TileState.current;
    final dotColor = isUpcoming ? AppColors.border : data.color;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: isCurrent ? AppColors.white : dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: dotColor, width: isCurrent ? 5 : 2),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: isUpcoming ? AppColors.border : data.color.withValues(alpha: 0.35),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      data.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (isCurrent ? AppTextStyles.titleSmall : AppTextStyles.labelLarge)
                          .copyWith(
                            color: isUpcoming ? AppColors.mutedText : AppColors.primaryText,
                          ),
                    ),
                  ),
                  if (data.time != null) ...[
                    const SizedBox(height: 2),
                    Expanded(
                      child: Text(
                        AppDate.dateTime(data.time!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
