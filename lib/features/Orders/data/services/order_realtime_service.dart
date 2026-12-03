import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

class OrderChange {
  const OrderChange({required this.id, this.status, this.paymentStatus});

  final String id;
  final String? status;
  final String? paymentStatus;
}

/// Pushes updates of the signed-in customer's orders (Supabase Realtime).
///
/// The channel opens when the first screen listens and closes when the last
/// one stops, so nothing stays connected in the background. Realtime applies
/// the table's RLS, so a customer only ever receives their own orders.
class OrderRealtimeService {
  OrderRealtimeService(this._client) {
    _controller = StreamController<OrderChange>.broadcast(
      onListen: _open,
      onCancel: _close,
    );
  }

  final SupabaseClient _client;
  late final StreamController<OrderChange> _controller;
  RealtimeChannel? _channel;

  Stream<OrderChange> get changes => _controller.stream;

  void _open() {
    if (_channel != null) return;

    _channel = _client
        .channel('my-orders')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
          callback: _onUpdate,
        )
        .subscribe();
  }

  void _onUpdate(PostgresChangePayload payload) {
    final record = payload.newRecord;
    final id = record['id'];
    if (id is! String) return;

    _controller.add(
      OrderChange(
        id: id,
        status: record['status'] as String?,
        paymentStatus: record['payment_status'] as String?,
      ),
    );
  }

  void _close() {
    final channel = _channel;
    _channel = null;
    if (channel != null) unawaited(_client.removeChannel(channel));
  }
}
