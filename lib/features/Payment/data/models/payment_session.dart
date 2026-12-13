 class PaymentSession {
  const PaymentSession({required this.checkoutUrl, required this.returnUrl});

   final String checkoutUrl;
  final String returnUrl;

  factory PaymentSession.fromJson(Map<String, dynamic> json) {
    return PaymentSession(
      checkoutUrl: json['checkout_url'] as String,
      returnUrl: json['return_url'] as String,
    );
  }
}
