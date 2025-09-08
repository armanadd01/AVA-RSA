import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/error_utils.dart';

class NotificationService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _fcmTokenKey = 'fcm_token';
  static final StreamController<RemoteMessage> _messageStreamController =
      StreamController<RemoteMessage>.broadcast();

  static Stream<RemoteMessage> get messageStream => _messageStreamController.stream;

  /// Initialize FCM and local notifications
  static Future<void> initialize() async {
    try {
      // Request permission for iOS
      await _requestPermissions();
      
      // Initialize local notifications
      await _initializeLocalNotifications();
      
      // Get the FCM token
      await getFcmToken();
      
      // Handle foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      
      // Handle when the app is in the background but opened
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _handleMessage(message);
      });
      
      // Handle when the app is terminated
      final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        _handleMessage(initialMessage);
      }
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to initialize notifications');
    }
  }

  /// Request notification permissions
  static Future<void> _requestPermissions() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      
      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint('User granted permission');
      } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
        debugPrint('User granted provisional permission');
      } else {
        debugPrint('User declined or has not accepted permission');
      }
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to request notification permissions');
    }
  }

  /// Initialize local notifications
  static Future<void> _initializeLocalNotifications() async {
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      
      final DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
        requestSoundPermission: true,
        requestBadgePermission: true,
        requestAlertPermission: true,
        notificationCategories: [
          DarwinNotificationCategory(
            'ride_requests',
            actions: <DarwinNotificationAction>[
              DarwinNotificationAction.plain('accept', 'Accept'),
              DarwinNotificationAction.plain('reject', 'Reject'),
            ],
          ),
        ],
      );
      
      final InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );
      
      await _localNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (details) {
          // Handle notification tap
          final payload = details.payload;
          if (payload != null) {
            debugPrint('Notification payload: $payload');
          }
        },
      );
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to initialize local notifications');
    }
  }

  /// Get the FCM token and save it
  static Future<String?> getFcmToken() async {
    try {
      // Check if we already have a token
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_fcmTokenKey);
      
      if (savedToken != null) {
        return savedToken;
      }
      
      // Get a new token
      final token = await _firebaseMessaging.getToken();
      
      if (token != null) {
        await prefs.setString(_fcmTokenKey, token);
        debugPrint('FCM Token: $token');
        
        // TODO: Send the token to your server
        // await _sendTokenToServer(token);
      }
      
      return token;
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to get FCM token');
      return null;
    }
  }

  /// Handle foreground messages
  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    try {
      // Show a local notification
      await _showLocalNotification(message);
      
      // Add to message stream
      _messageStreamController.add(message);
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to handle foreground message');
    }
  }

  /// Show a local notification
  static Future<void> _showLocalNotification(RemoteMessage message) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        'high_importance_channel',
        'High Importance Notifications',
        channelDescription: 'This channel is used for important notifications.',
        importance: Importance.max,
        priority: Priority.high,
        ticker: 'ticker',
        styleInformation: BigTextStyleInformation(''),
      );
      
      final iosDetails = DarwinNotificationDetails();
      
      final platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      await _localNotificationsPlugin.show(
        message.hashCode,
        message.notification?.title,
        message.notification?.body,
        platformDetails,
        payload: message.data.toString(),
      );
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to show local notification');
    }
  }

  /// Handle incoming messages
  static void _handleMessage(RemoteMessage message) {
    try {
      debugPrint('Handling message: ${message.messageId}');
      debugPrint('Message data: ${message.data}');
      
      // Add to message stream
      _messageStreamController.add(message);
      
      // Handle different message types
      final data = message.data;
      final type = data['type'];
      
      switch (type) {
        case 'ride_request':
          _handleRideRequest(data);
          break;
        case 'ride_status':
          _handleRideStatusUpdate(data);
          break;
        case 'payment':
          _handlePaymentNotification(data);
          break;
        // Add more cases as needed
      }
    } catch (e, stackTrace) {
      FirebaseCrashlytics.instance.recordError(e, stackTrace);
    }
  }

  /// Handle ride request notification
  static void _handleRideRequest(Map<String, dynamic> data) {
    // TODO: Implement ride request handling
    debugPrint('New ride request: $data');
  }

  /// Handle ride status update
  static void _handleRideStatusUpdate(Map<String, dynamic> data) {
    // TODO: Implement ride status update handling
    debugPrint('Ride status update: $data');
  }

  /// Handle payment notification
  static void _handlePaymentNotification(Map<String, dynamic> data) {
    // TODO: Implement payment notification handling
    debugPrint('Payment notification: $data');
  }

  /// Subscribe to a topic
  static Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      debugPrint('Subscribed to topic: $topic');
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to subscribe to topic');
    }
  }

  /// Unsubscribe from a topic
  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      debugPrint('Unsubscribed from topic: $topic');
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to unsubscribe from topic');
    }
  }

  /// Clear all notifications
  static Future<void> clearAllNotifications() async {
    try {
      await _localNotificationsPlugin.cancelAll();
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to clear notifications');
    }
  }

  /// Dispose resources
  static void dispose() {
    _messageStreamController.close();
  }
}
