import 'package:get_it/get_it.dart';
import 'package:sooq/core/services/notifications/push_notification_service.dart';
import 'package:sooq/core/services/notifications/viewed_order_tracker.dart';
import 'package:sooq/core/services/supabase/supabase_auth_services.dart';
import 'package:sooq/core/services/supabase/supabase_client.dart';
import 'package:sooq/features/Address/data/repos/address_repo.dart';
import 'package:sooq/features/Address/data/repos/address_repo_impl.dart';
import 'package:sooq/features/Address/data/services/geocoding_service.dart';
import 'package:sooq/features/Address/data/services/location_service.dart';
import 'package:sooq/features/Address/presentation/cubits/addresses_cubit/addresses_cubit.dart';
import 'package:sooq/features/Auth/data/repos/auth_repo.dart';
import 'package:sooq/features/Auth/data/repos/auth_repo_impl.dart';
import 'package:sooq/features/Home/data/local/products_local_data_source.dart';
import 'package:sooq/features/Home/data/repos/category_product_repo/category_product_repo.dart';
import 'package:sooq/features/Home/data/repos/category_product_repo/category_product_repo_impl.dart';
import 'package:sooq/features/Home/data/repos/home_repo/home_repo.dart';
import 'package:sooq/features/Home/data/repos/home_repo/home_repo_impl.dart';
import 'package:sooq/features/Orders/data/repos/order_repo.dart';
import 'package:sooq/features/Orders/data/repos/order_repo_impl.dart';
import 'package:sooq/features/Orders/data/services/order_realtime_service.dart';
import 'package:sooq/features/Payment/data/repos/payment_repo.dart';
import 'package:sooq/features/Payment/data/repos/payment_repo_impl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final getIt = GetIt.instance;

void setUpGetIt() {
  getIt.registerLazySingleton<SupabaseClient>(() => SupabaseClientManager.client);
  getIt.registerLazySingleton<AuthService>(() => AuthService(getIt<SupabaseClient>()));
getIt.registerLazySingleton<PushNotificationService>(
    () => PushNotificationService(getIt<SupabaseClient>()),
    dispose: (service) => service.dispose(),
  );
  getIt.registerLazySingleton<AuthRepo>(
    () => AuthRepoImpl(getIt<AuthService>(), getIt<PushNotificationService>()),
  );
  getIt.registerLazySingleton<AddressRepo>(() => AddressRepoImpl(getIt<SupabaseClient>()));
  getIt.registerLazySingleton<LocationService>(() => GeolocatorLocationService());
  getIt.registerLazySingleton<GeocodingService>(() => NominatimGeocodingService());
  getIt.registerLazySingleton<OrderRepo>(() => OrderRepoImpl(getIt<SupabaseClient>()));
  getIt.registerLazySingleton<OrderRealtimeService>(
    () => OrderRealtimeService(getIt<SupabaseClient>()),
  );
  getIt.registerLazySingleton<PaymentRepo>(() => PaymentRepoImpl(getIt<SupabaseClient>()));
  getIt.registerLazySingleton<HomeRepo>(() => HomeRepoImpl(getIt<SupabaseClient>()));
  getIt.registerLazySingleton<CategoryProductsRepo>(
    () => CategoryProductRepoImpl(getIt<SupabaseClient>(), ProductsLocalDataSource()),
  );
  getIt.registerLazySingleton<ViewedOrderTracker>(() => ViewedOrderTracker());
  getIt.registerLazySingleton<AddressesCubit>(() => AddressesCubit(getIt<AddressRepo>()));
}
