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

   final String? loadError;

   final String? actionError;

   final String? notice;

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
