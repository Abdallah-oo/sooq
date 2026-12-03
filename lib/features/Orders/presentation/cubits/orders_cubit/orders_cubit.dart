import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sooq/features/Orders/data/models/order_model.dart';
import 'package:sooq/features/Orders/data/repos/order_repo.dart';
import 'package:sooq/features/Orders/data/services/order_realtime_service.dart';

part 'orders_state.dart';

class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit(this._repo, OrderRealtimeService realtime)
    : super(const OrdersState(isLoading: true)) {
    // The store confirmed / delivered / cancelled one of my orders: refresh the list.
    _realtimeSub = realtime.changes.listen((_) => _scheduleRefresh());
  }

  final OrderRepo _repo;
  late final StreamSubscription<OrderChange> _realtimeSub;
  Timer? _refreshDebounce;

  /// Several updates can arrive together: reload once.
  void _scheduleRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!isClosed) fetchOrders(silent: true);
    });
  }

  /// [silent] keeps the current list visible (pull-to-refresh / coming back
  /// from the details screen) and reports failures as a transient `actionError`.
  Future<void> fetchOrders({bool silent = false}) async {
    if (!silent) emit(state.copyWith(isLoading: true));

    final result = await _repo.getOrders();
    result.fold(
      (e) => emit(
        silent
            ? state.copyWith(actionError: e.message)
            : state.copyWith(isLoading: false, loadError: e.message),
      ),
      (orders) => emit(state.copyWith(isLoading: false, orders: orders)),
    );
  }

  @override
  Future<void> close() {
    _refreshDebounce?.cancel();
    _realtimeSub.cancel();
    return super.close();
  }
}
