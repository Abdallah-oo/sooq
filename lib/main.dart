import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:sooq/core/routing/app_router.dart';
import 'package:sooq/core/routing/routes.dart';
import 'package:sooq/core/services/hive/hive_services.dart';
import 'package:sooq/core/services/notifications/push_message.dart';
import 'package:sooq/core/services/notifications/push_notification_service.dart';
import 'package:sooq/core/services/notifications/viewed_order_tracker.dart';
import 'package:sooq/core/services/supabase/supabase_constants.dart';
import 'package:sooq/core/utils/di/get_it.dart';
import 'package:sooq/core/utils/setup_bloc_observer.dart';
import 'package:sooq/features/Cart/data/models/cart_item.dart';
import 'package:sooq/features/Home/data/models/product_model.dart';
import 'package:sooq/sooq_app.dart';
import 'package:sooq/core/widgets/in_app_banner.dart';
import 'package:sooq/features/Orders/data/models/order_enums.dart';
import 'package:sooq/features/Orders/presentation/order_status_style.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = SetupBlocObserver();
  await _initHive();
  await _initFirebase();
  await Supabase.initialize(url: SupabaseConstants.url, anonKey: SupabaseConstants.anonKey);
  setUpGetIt(); // after Supabase.initialize: repos depend on Supabase.instance
  runApp(const SooqApp());

  final push = getIt<PushNotificationService>();

  // Tapping an order notification (app in the background / closed) opens that order.
  push.initTapHandling((orderId) => AppRouter.router.push(Routes.orderDetails, extra: orderId));

  // Notifications that arrive while the app is open are shown as a banner on top.
  push.listenToForegroundMessages(_showForegroundNotification);
}

void _showForegroundNotification(PushMessage message) {
  final orderId = message.orderId;

  // The customer is already looking at this order: live tracking just told them.
  if (orderId != null && getIt<ViewedOrderTracker>().isViewing(orderId)) return;

  final overlay = AppRouter.router.routerDelegate.navigatorKey.currentState?.overlay;
  if (overlay == null) return;

  InAppBanner.show(
    overlay,
    title: message.title,
    body: message.body,
    icon: _iconFor(message),
    onTap: orderId == null
        ? null
        : () => AppRouter.router.push(Routes.orderDetails, extra: orderId),
  );
}

IconData _iconFor(PushMessage message) {
  final status = message.status;
  if (status == null) return Icons.notifications_active_rounded;

  // An unchanged "pending" status means the push is about the payment.
  final isPaymentUpdate =
      status == OrderStatus.pending.dbValue &&
      (message.paymentStatus == PaymentStatus.paid.dbValue ||
          message.paymentStatus == PaymentStatus.refunded.dbValue);
  if (isPaymentUpdate) return Icons.payments_rounded;

  return OrderStatus.fromDb(status).icon;
}

/// Reads google-services.json (Android) / GoogleService-Info.plist (iOS).
/// If they are missing the app still works, just without push notifications.
Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase is not configured, push notifications are disabled: $e');
  }
}

Future<void> _initHive() async {
  await Hive.initFlutter();
  _registerHiveAdapters();
  await _openHiveBoxes();
}

void _registerHiveAdapters() {
  Hive.registerAdapter((ProductModelAdapter()));
  Hive.registerAdapter((CartItemAdapter()));
}

Future<void> _openHiveBoxes() async {
  await Future.wait([
    Hive.openBox(HiveService.productsBoxName),
    Hive.openBox(HiveService.cartBoxName),
  ]);
}
