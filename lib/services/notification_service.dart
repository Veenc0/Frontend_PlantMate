import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Handles background FCM messages (must be top-level)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await _showLocalNotification(message);
}

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

Future<void> _showLocalNotification(RemoteMessage message) async {
  try {
    const channel = AndroidNotificationChannel(
      'plant_alerts',
      'Plant Alerts',
      importance: Importance.high,
    );
    await _localNotifications.show(
      message.hashCode,
      message.notification?.title ?? 'PlantMate',
      message.notification?.body,
      NotificationDetails(
        android: AndroidNotificationDetails(channel.id, channel.name,
            importance: Importance.high),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  } catch (e) {
    debugPrint('FCM local notification error: $e');
  }
}

class NotificationService {
  static final _messaging = FirebaseMessaging.instance;

  static Future<void> init() async {
    // Each step is wrapped individually — a failure in one must never crash the app.
    try {
      await _messaging.requestPermission(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('FCM permission request failed: $e');
    }

    try {
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await _localNotifications.initialize(initSettings);
    } catch (e) {
      debugPrint('Local notifications init failed: $e');
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      FirebaseMessaging.onMessage.listen((message) {
        _showLocalNotification(message);
      });
    } catch (e) {
      debugPrint('FCM handler setup failed: $e');
    }

    // Token registration can fail on iOS without APNs entitlement — that's fine.
    await _registerToken();

    try {
      _messaging.onTokenRefresh.listen(_saveToken);
    } catch (e) {
      debugPrint('FCM token refresh listener failed: $e');
    }
  }

  static Future<void> _registerToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(token);
    } catch (e) {
      // Expected on iOS without Push Notifications capability / paid dev account.
      debugPrint('FCM token unavailable: $e');
    }
  }

  static Future<void> _saveToken(String token) async {
    try {
      await FirebaseDatabase.instance
          .ref('fcmTokens/$token')
          .set(DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('FCM token save failed: $e');
    }
  }
}
