import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:sooq/core/routing/app_router.dart';
import 'package:sooq/core/services/hive/hive_services.dart';
import 'package:sooq/core/services/notifications/push_notification_service.dart';
import 'package:sooq/core/services/notifications/viewed_order_tracker.dart';
import 'package:sooq/core/services/supabase/supabase_constants.dart';
import 'package:sooq/core/utils/di/get_it.dart';
import 'package:sooq/core/utils/setup_bloc_observer.dart';
import 'package:sooq/features/Cart/data/models/cart_item.dart';
import 'package:sooq/features/Home/data/models/product_model.dart';
import 'package:sooq/features/Orders/presentation/views/notifications/helper/order_notification_handler.dart';
import 'package:sooq/sooq_app.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = SetupBlocObserver();
  await _initHive();
  await _initFirebase();
  await Supabase.initialize(url: SupabaseConstants.url, anonKey: SupabaseConstants.anonKey);
  setUpGetIt();
  runApp(const SooqApp());
  _startNotifications();
}

void _startNotifications() {
  OrderNotificationHandler(
    push: getIt<PushNotificationService>(),
    viewedOrder: getIt<ViewedOrderTracker>(),
    router: AppRouter.router,
  ).start();
}

Future<void> _initFirebase() async {

    await Firebase.initializeApp();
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
