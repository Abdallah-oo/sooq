abstract final class Money {
  static const String symbol = 'EGP';

  static String format(num value) => '$symbol${value.toStringAsFixed(2)}';
}
