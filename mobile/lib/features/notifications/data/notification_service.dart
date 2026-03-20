import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/utils/sound_player.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('[FCM] Background message: ${message.messageId}');
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  Future<void> initialise(Dio dio) async {
    final messaging = FirebaseMessaging.instance;

    // Register background handler (must be top-level function)
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Request permissions (iOS / macOS)
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // Upload FCM token to backend (getToken fails silently on simulator)
    try {
      final token = await messaging.getToken();
      if (token != null) await _uploadToken(dio, token);
      messaging.onTokenRefresh.listen((t) => _uploadToken(dio, t));
    } catch (e) {
      debugPrint('[FCM] getToken failed (simulator?): $e');
    }

    // Foreground messages
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('[FCM] Foreground: ${message.notification?.title}');
      _handleDataPayload(message.data);
    });

    // Tap on notification when app is in background / terminated
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint('[FCM] Opened from: ${message.notification?.title}');
    });
  }

  Future<void> _uploadToken(Dio dio, String token) async {
    try {
      await dio.patch(ApiEndpoints.fcmToken, data: {'fcmToken': token});
    } catch (e) {
      debugPrint('[FCM] Token upload failed: $e');
    }
  }

  void _handleDataPayload(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    switch (type) {
      case 'TASK_ARCHIVED':
        SoundPlayer.instance.playTaskArchived();
        break;
      default:
        break;
    }
  }
}
