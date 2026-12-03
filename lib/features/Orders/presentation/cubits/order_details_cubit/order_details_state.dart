part of 'order_details_cubit.dart';

class OrderDetailsState {
  const OrderDetailsState({
    this.isLoading = false,
    this.isCancelling = false,
    this.order,
    this.loadError,
    this.actionError,
    this.notice,
  });

  final bool isLoading;
  final bool isCancelling;
  final OrderModel? order;

  /// Full-screen error (order could not be loaded).
  final String? loadError;

  /// Transient error shown as a snackbar.
  final String? actionError;

  /// Live status change shown as a snackbar ("Your order is now preparing").
  final String? notice;

  /// Errors reset when not passed (same convention as `HomeState`).
  OrderDetailsState copyWith({
    bool? isLoading,
    bool? isCancelling,
    OrderModel? order,
    String? loadError,
    String? actionError,
    String? notice,
  }) {
    return OrderDetailsState(
      isLoading: isLoading ?? this.isLoading,
      isCancelling: isCancelling ?? this.isCancelling,
      order: order ?? this.order,
      loadError: loadError,
      actionError: actionError,
      notice: notice,
    );
  }
}
