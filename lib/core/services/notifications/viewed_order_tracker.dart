/// Remembers which order screen is open.
///
/// A push about the order the customer is already looking at is not shown:
/// the live tracking screen has just told them the same thing.
class ViewedOrderTracker {
  String? _orderId;

  void open(String orderId) => _orderId = orderId;

  /// Only clears when [orderId] is still the one being tracked (screens can stack).
  void close(String orderId) {
    if (_orderId == orderId) _orderId = null;
  }

  bool isViewing(String orderId) => _orderId == orderId;
}
