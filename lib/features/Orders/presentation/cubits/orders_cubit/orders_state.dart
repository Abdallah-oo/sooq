part of 'orders_cubit.dart';

class OrdersState {
  const OrdersState({
    this.isLoading = false,
    this.orders = const [],
    this.loadError,
    this.actionError,
  });

  final bool isLoading;
  final List<OrderModel> orders;
  final String? loadError;
  final String? actionError;

  OrdersState copyWith({
    bool? isLoading,
    List<OrderModel>? orders,
    String? loadError,
    String? actionError,
  }) {
    return OrdersState(
      isLoading: isLoading ?? this.isLoading,
      orders: orders ?? this.orders,
      loadError: loadError,
      actionError: actionError,
    );
  }
}
