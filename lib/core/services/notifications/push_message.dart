import 'package:firebase_messaging/firebase_messaging.dart';

/// A push notification reduced to what the app needs (keeps FCM types out of the UI).
class PushMessage {
  const PushMessage({
    required this.title,
    required this.body,
    this.orderId,
    this.status,
    this.paymentStatus,
  });

  final String title;
  final String body;

  /// Set for order notifications (see `notify-order-status`).
  final String? orderId;
  final String? status;
  final String? paymentStatus;

  factory PushMessage.fromRemote(RemoteMessage message) {
    return PushMessage(
      title: message.notification?.title ?? '',
      body: message.notification?.body ?? '',
      orderId: message.data['order_id'] as String?,
      status: message.data['status'] as String?,
      paymentStatus: message.data['payment_status'] as String?,
    );
  }
}
