import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sooq/core/routing/routes.dart';
import 'package:sooq/core/services/notifications/push_message.dart';
import 'package:sooq/core/services/notifications/push_notification_service.dart';
import 'package:sooq/core/services/notifications/viewed_order_tracker.dart';
import 'package:sooq/core/widgets/in_app_banner.dart';
import 'package:sooq/features/Orders/data/models/order_enums.dart';
import 'package:sooq/features/Orders/presentation/order_status_style.dart';

/// Everything that happens when an order push arrives or is tapped.
/// Keeps `main.dart` free of notification details.
class OrderNotificationHandler {
  OrderNotificationHandler({
    required PushNotificationService push,
    required ViewedOrderTracker viewedOrder,
    required GoRouter router,
  }) : _push = push,
       _viewedOrder = viewedOrder,
       _router = router;

  final PushNotificationService _push;
  final ViewedOrderTracker _viewedOrder;
  final GoRouter _router;

  void start() {
    // App in the background / closed: tapping the system notification opens the order.
    _push.initTapHandling(_openOrder);

    // App open: FCM shows nothing, so we show our own banner.
    _push.listenToForegroundMessages(_showBanner);
  }

  void _openOrder(String orderId) {
    _router.push(Routes.orderDetails, extra: orderId);
  }

  void _showBanner(PushMessage message) {
    final orderId = message.orderId;

    // The customer is already looking at this order: live tracking just told them.
    if (orderId != null && _viewedOrder.isViewing(orderId)) return;

    final overlay = _router.routerDelegate.navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    InAppBanner.show(
      overlay,
      title: message.title,
      body: message.body,
      icon: message.icon,
      onTap: orderId == null ? null : () => _openOrder(orderId),
    );
  }
}

extension on PushMessage {
  /// Icon of the banner: the order status, or a payment icon for payment pushes.
  IconData get icon {
    final current = status;
    if (current == null) return Icons.notifications_active_rounded;

    // An unchanged "pending" status means the push is about the payment.
    final isPaymentUpdate =
        current == OrderStatus.pending.dbValue &&
        (paymentStatus == PaymentStatus.paid.dbValue ||
            paymentStatus == PaymentStatus.refunded.dbValue);
    if (isPaymentUpdate) return Icons.payments_rounded;

    return OrderStatus.fromDb(current).icon;
  }
}
