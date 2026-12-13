import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sooq/core/services/notifications/viewed_order_tracker.dart';
import 'package:sooq/features/Orders/data/models/order_enums.dart';
import 'package:sooq/features/Orders/data/models/order_model.dart';
import 'package:sooq/features/Orders/data/repos/order_repo.dart';
import 'package:sooq/features/Orders/data/services/order_realtime_service.dart';

part 'order_details_state.dart';

class OrderDetailsCubit extends Cubit<OrderDetailsState> {
  OrderDetailsCubit(this._repo, OrderRealtimeService realtime, this._tracker, this._orderId)
    : super(const OrderDetailsState(isLoading: true)) {
    _tracker.open(_orderId);
    _realtimeSub = realtime.changes
        .where((change) => change.id == _orderId)
        .listen((_) => fetchOrder(silent: true));
  }

  final OrderRepo _repo;
  final ViewedOrderTracker _tracker;
  final String _orderId;
  late final StreamSubscription<OrderChange> _realtimeSub;

   String? _noticeFor(OrderModel? previous, OrderModel next) {
    if (previous == null) return null;

    if (next.paymentMethod.isOnline &&
        previous.paymentStatus != PaymentStatus.paid &&
        next.paymentStatus == PaymentStatus.paid) {
      return 'Payment received';
    }
    if (previous.status != next.status) {
      return switch (next.status) {
        OrderStatus.cancelled => 'Your order was cancelled',
        OrderStatus.delivered => 'Your order was delivered',
        _ => 'Your order is now ${next.status.label.toLowerCase()}',
      };
    }
    return null;
  }

  Future<void> fetchOrder({bool silent = false}) async {
    if (!silent) emit(state.copyWith(isLoading: true));

    final result = await _repo.getOrder(_orderId);
    result.fold(
      (e) => emit(
        silent
            ? state.copyWith(actionError: e.message)
            : state.copyWith(isLoading: false, loadError: e.message),
      ),
      (order) => emit(
        state.copyWith(isLoading: false, order: order, notice: _noticeFor(state.order, order)),
      ),
    );
  }

  Future<void> cancelOrder() async {
    if (state.isCancelling || state.order == null) return;
    emit(state.copyWith(isCancelling: true));

    final result = await _repo.cancelOrder(_orderId);
    await result.fold((e) async {
      emit(state.copyWith(isCancelling: false, actionError: e.message));
       await fetchOrder(silent: true);
    }, (order) async => emit(state.copyWith(isCancelling: false, order: order)));
  }

  @override
  Future<void> close() {
    _tracker.close(_orderId);
    _realtimeSub.cancel();
    return super.close();
  }
}
