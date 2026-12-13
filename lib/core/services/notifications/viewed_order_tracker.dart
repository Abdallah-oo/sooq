class ViewedOrderTracker {
  String? _orderId;

  void open(String orderId) => _orderId = orderId;

  void close(String orderId) {
    if (_orderId == orderId) _orderId = null;
  }

  bool isViewing(String orderId) => _orderId == orderId;
}
