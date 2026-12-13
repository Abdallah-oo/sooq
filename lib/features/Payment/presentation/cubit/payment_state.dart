part of 'payment_cubit.dart';

enum PaymentFlowStatus { creating, awaiting, verifying, paid, failed, timeout, error }

class PaymentState {
  const PaymentState({
    required this.order,
    this.status = PaymentFlowStatus.creating,
    this.session,
    this.errorMessage,
  });

  final OrderModel order;
  final PaymentFlowStatus status;
  final PaymentSession? session;
  final String? errorMessage;

  PaymentState copyWith({
    OrderModel? order,
    PaymentFlowStatus? status,
    PaymentSession? session,
    String? errorMessage,
  }) {
    return PaymentState(
      order: order ?? this.order,
      status: status ?? this.status,
      session: session ?? this.session,
      errorMessage: errorMessage,
    );
  }
}
