import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../config/app_config.dart';
import '../network/api_client.dart';

class FirebasePushService {
  FirebasePushService._();

  static final FirebasePushService instance = FirebasePushService._();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static bool _initialized = false;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static const AndroidNotificationChannel _orderChannel =
      AndroidNotificationChannel(
    'xevrona_orders',
    'XEVRONA order updates',
    description: 'Order confirmations and status updates',
    importance: Importance.high,
  );

  ApiClient? _api;
  String? _role;
  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _foregroundMessages;

  static bool get isConfigured => _initialized;

  static Future<void> initialize() async {
    if (_initialized || !AppConfig.firebaseConfigured) return;
    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: AppConfig.firebaseApiKey,
          appId: AppConfig.firebaseAppId,
          messagingSenderId: AppConfig.firebaseMessagingSenderId,
          projectId: AppConfig.firebaseProjectId,
          iosBundleId: AppConfig.firebaseIosBundleId.isEmpty
              ? null
              : AppConfig.firebaseIosBundleId,
        ),
      );
      const initializationSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _localNotifications.initialize(initializationSettings);
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_orderChannel);
      FirebaseMessaging.onMessage.listen(_showForegroundNotification);
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );
      _initialized = true;
    } catch (_) {
      // Missing or invalid Firebase configuration must not prevent shopping.
      _initialized = false;
    }
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _localNotifications.show(
      notification.hashCode,
      notification.title ?? 'XEVRONA',
      notification.body ?? '',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _orderChannel.id,
          _orderChannel.name,
          channelDescription: _orderChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  String? get _platform {
    if (kIsWeb) return null;
    if (defaultTargetPlatform == TargetPlatform.android) return 'android';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ios';
    return null;
  }

  Future<bool> activateCustomer(ApiClient api) => _activate(api, 'customer');
  Future<bool> activateStaff(ApiClient api) => _activate(api, 'staff');

  Future<bool> restoreCustomerIfEnabled(ApiClient api) async {
    if (await _storage.read(key: 'settings_push_enabled_customer') != 'true') {
      return false;
    }
    return activateCustomer(api);
  }

  Future<bool> restoreStaffIfEnabled(ApiClient api) async {
    if (await _storage.read(key: 'settings_push_enabled_staff') != 'true') {
      return false;
    }
    return activateStaff(api);
  }

  Future<bool> enableCustomer(ApiClient api) async {
    final enabled = await activateCustomer(api);
    if (enabled) {
      await _storage.write(
          key: 'settings_push_enabled_customer', value: 'true');
    }
    return enabled;
  }

  Future<bool> staffNotificationsEnabled() async =>
      await _storage.read(key: 'settings_push_enabled_staff') == 'true';

  Future<bool> enableStaff(ApiClient api) async {
    final enabled = await activateStaff(api);
    if (enabled) {
      await _storage.write(key: 'settings_push_enabled_staff', value: 'true');
    }
    return enabled;
  }

  Future<void> disableStaff(ApiClient api) async {
    await _deactivate(api, 'staff');
    await _storage.write(key: 'settings_push_enabled_staff', value: 'false');
  }

  Future<void> disableCustomer(ApiClient api) async {
    await _deactivate(api, 'customer');
    await _storage.write(key: 'settings_push_enabled_customer', value: 'false');
  }

  Future<bool> _activate(ApiClient api, String role) async {
    if (!_initialized || _platform == null) return false;
    try {
      if (_role != null && (_role != role || !identical(_api, api))) {
        await _deactivate(_api, _role!);
      }
      _api = api;
      _role = role;
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (permission.authorizationStatus == AuthorizationStatus.denied) {
        return false;
      }
      final token = await messaging.getToken();
      if (token == null || token.isEmpty) return false;
      await _register(token);
      _tokenRefresh ??= messaging.onTokenRefresh.listen((nextToken) {
        unawaited(_register(nextToken));
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _register(String token) async {
    final api = _api;
    final role = _role;
    final platform = _platform;
    if (api == null || role == null || platform == null) return;
    try {
      await api.post(
        role == 'staff'
            ? '/api/staff/mobile/push-token'
            : '/api/customer/push-token',
        body: {'action': 'register', 'token': token, 'platform': platform},
      );
    } catch (_) {
      // The next app activation retries registration.
    }
  }

  Future<void> deactivateCustomer(ApiClient api) =>
      _deactivate(api, 'customer');
  Future<void> deactivateStaff(ApiClient api) => _deactivate(api, 'staff');

  Future<void> _deactivate(ApiClient? api, String role) async {
    if (!_initialized || api == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await api.post(
          role == 'staff'
              ? '/api/staff/mobile/push-token'
              : '/api/customer/push-token',
          body: {'action': 'unregister', 'token': token},
        );
      }
    } catch (_) {
      // Sign-out must remain possible if Firebase is unavailable.
    }
    if (_role == role && identical(_api, api)) {
      await _tokenRefresh?.cancel();
      _tokenRefresh = null;
      _api = null;
      _role = null;
    }
  }
}
