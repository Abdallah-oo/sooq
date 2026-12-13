part of 'checkout_cubit.dart';

class CheckoutState {
  const CheckoutState({
    this.isLoading = true,
    this.loadError,
    this.address,
    this.quote,
    this.paymentMethod = PaymentMethod.cod,
    this.promoError,
    this.isUpdatingQuote = false,
    this.isPlacing = false,
    this.placeError,
    this.placedOrder,
  });

  final bool isLoading;
  final String? loadError;

  final AddressModel? address;

  final OrderQuote? quote;
  final PaymentMethod paymentMethod;

  final bool isUpdatingQuote;
  final String? promoError;

  final bool isPlacing;

  final String? placeError;

  final OrderModel? placedOrder;

  CheckoutState copyWith({
    bool? isLoading,
    AddressModel? address,
    OrderQuote? quote,
    PaymentMethod? paymentMethod,
    bool? isUpdatingQuote,
    String? promoError,
    bool? isPlacing,
    String? placeError,
    OrderModel? placedOrder,
  }) {
    return CheckoutState(
      isLoading: isLoading ?? this.isLoading,
      address: address ?? this.address,
      quote: quote ?? this.quote,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isUpdatingQuote: isUpdatingQuote ?? this.isUpdatingQuote,
      promoError: promoError,
      isPlacing: isPlacing ?? this.isPlacing,
      placeError: placeError,
      placedOrder: placedOrder ?? this.placedOrder,
    );
  }
}
