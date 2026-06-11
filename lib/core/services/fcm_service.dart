import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'supabase_service.dart';

/// Background message handler — must be top-level function.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase already initialised by the system at this point.
  debugPrint('[FCM] Background message: ${message.notification?.title}');
}

class FCMService {
  FCMService._();

  static final _fcm = FirebaseMessaging.instance;

  static Future<void> initialize() async {
    await Firebase.initializeApp();

    // Register background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Request permission (iOS / web — Android grants by default)
    await _fcm.requestPermission(
      alert: true, badge: true, sound: true,
    );

    // Get and save the FCM token to Supabase so Edge Functions can target it
    final token = await _fcm.getToken();
    if (token != null) await _saveTokenToSupabase(token);

    // Refresh token when it rotates
    _fcm.onTokenRefresh.listen(_saveTokenToSupabase);

    // Handle notification taps when app is in foreground
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('[FCM] Foreground: ${message.notification?.title}');
      // In-app snackbar / banner shown via global messenger key
    });

    // Handle notification tap when app is in background/terminated
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint('[FCM] Opened from notification: ${message.data}');
      // Navigate to relevant screen based on message.data['route']
    });
  }

  static Future<void> _saveTokenToSupabase(String token) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) return;
    try {
      await SupabaseService.client
          .from('photographers')
          .update({'fcm_token': token})
          .eq('id', userId);
    } catch (_) {
      // Non-fatal — token will be saved on next app start
    }
  }

  static Future<String?> get currentToken => _fcm.getToken();
}
