import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/core/theme/app_text_styles.dart';
import 'package:sooq/core/utils/app_date.dart';
import 'package:sooq/core/utils/custom_text.dart';
import 'package:sooq/features/Orders/data/models/order_enums.dart';
import 'package:sooq/features/Orders/data/models/order_model.dart';
import 'package:sooq/features/Orders/presentation/order_status_style.dart';
import 'package:sooq/features/Orders/presentation/views/widgets/order_progress_bar.dart';
import 'package:sooq/features/Orders/presentation/views/widgets/order_status_chip.dart';

/// Top card of the order screen: what is happening with the order right now.
class OrderStatusHero extends StatelessWidget {
  const OrderStatusHero({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    // An online order that is not paid yet is waiting on the customer, not the store.
    final awaitingPayment = order.canPay;

    final color = awaitingPayment ? Colors.orange : order.status.color;
    final icon = awaitingPayment ? Icons.hourglass_top_rounded : order.status.icon;
    final title = awaitingPayment ? 'Waiting for payment' : order.status.heroTitle;
    final subtitle = awaitingPayment
        ? 'Complete the payment so the store can confirm your order'
        : order.status.heroSubtitle;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CustomText(text: 'Order #${order.orderNumber}', style: AppTextStyles.titleSmall),
              OrderStatusChip(status: order.status),
            ],
          ),
          const Gap(2),
          CustomText(text: AppDate.dateTime(order.createdAt), style: AppTextStyles.bodySmall),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: AppColors.border, thickness: 1, height: 1),
          ),
          // Fades when the status changes live.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Row(
              key: ValueKey('$title|$subtitle'),
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const Gap(14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CustomText(text: title, style: AppTextStyles.titleMedium),
                      const Gap(2),
                      CustomText(text: subtitle, maxLines: 2, style: AppTextStyles.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (order.status != OrderStatus.cancelled) ...[
            const Gap(18),
            OrderProgressBar(status: order.status),
          ],
        ],
      ),
    );
  }
}
