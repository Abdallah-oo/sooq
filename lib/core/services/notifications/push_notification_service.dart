import 'dart:async';
import 'package:sooq/core/services/notifications/push_message.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef OpenOrderCallback = void Function(String orderId);
typedef ForegroundMessageCallback = void Function(PushMessage message);

class PushNotificationService {
  PushNotificationService(this._client);

  final SupabaseClient _client;
  StreamSubscription<RemoteMessage>? _tapSub;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  bool _tapHandlingStarted = false;

  bool get _enabled => Firebase.apps.isNotEmpty;

  static FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  String get _platform => switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => 'other',
  };

  /// Taps on a notification: app in the background, or opened from a terminated state.
  Future<void> initTapHandling(OpenOrderCallback onOpenOrder) async {
    if (!_enabled || _tapHandlingStarted) return;
    _tapHandlingStarted = true;

    void open(RemoteMessage message) {
      final orderId = message.data['order_id'];
      if (orderId is String && orderId.isNotEmpty && _client.auth.currentSession != null) {
        onOpenOrder(orderId);
      }
    }

    _tapSub = FirebaseMessaging.onMessageOpenedApp.listen(open);

    try {
      final initial = await _messaging.getInitialMessage();
      if (initial != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => open(initial));
      }
    } catch (e) {
      debugPrint('Push: could not read the initial message: $e');
    }
  }

  /// Saves this phone's token for the signed-in customer. Safe to call often.
  Future<void> registerDevice() async {
    if (!_enabled || _client.auth.currentUser == null) return;

    try {
      _tokenRefreshSub ??= _messaging.onTokenRefresh.listen((token) {
        if (_client.auth.currentUser != null) _saveToken(token);
      });

      final token = await _messaging.getToken();
      if (token != null) await _saveToken(token);
    } catch (e) {
      debugPrint('Push: registration failed: $e');
    }
  }

  Future<void> _saveToken(String token) async {
    try {
      await _client.rpc(
        'register_device_token',
        params: {'p_token': token, 'p_platform': _platform},
      );
    } catch (e) {
      debugPrint('Push: could not save the token: $e');
    }
  }

  Future<AuthorizationStatus> permissionStatus() async {
    if (!_enabled) return AuthorizationStatus.denied;
    return (await _messaging.getNotificationSettings()).authorizationStatus;
  }

  /// Shows the system permission dialog. Registers the device when allowed.
  Future<bool> requestPermission() async {
    if (!_enabled) return false;

    try {
      final settings = await _messaging.requestPermission();
      final granted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (granted) await registerDevice();
      return granted;
    } catch (e) {
      debugPrint('Push: permission request failed: $e');
      return false;
    }
  }

  /// Sign out: this phone must stop receiving the previous customer's updates.
  /// Must run while the user is still signed in (the RPC checks the session).
  Future<void> unregisterDevice() async {
    if (!_enabled) return;

    try {
      final token = await _messaging.getToken();
      if (token != null && _client.auth.currentUser != null) {
        await _client
            .rpc('unregister_device_token', params: {'p_token': token})
            .timeout(const Duration(seconds: 5));
      }
      // A fresh token is issued for the next customer who signs in on this phone.
      await _messaging.deleteToken();
    } catch (e) {
      // Never block signing out because of notifications.
      debugPrint('Push: unregister failed: $e');
    }

    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
  }

  void listenToForegroundMessages(ForegroundMessageCallback onMessage) {
    if (!_enabled || _foregroundSub != null) return;
    _foregroundSub = FirebaseMessaging.onMessage.listen(
      (message) => onMessage(PushMessage.fromRemote(message)),
    );
  }

  /// Dispose the service
  Future<void> dispose() async {
    await _tapSub?.cancel();
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    _tapSub = null;
    _tokenRefreshSub = null;
    _tapHandlingStarted = false;
    _foregroundSub = null;
  }
}
