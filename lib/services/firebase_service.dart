import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;
  FirebaseStorage? _storage;
  FirebaseMessaging? _messaging;
  FirebaseAnalytics? _analytics;
  FirebaseCrashlytics? _crashlytics;

  // Getters
  FirebaseAuth get auth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get storage => _storage ?? FirebaseStorage.instance;
  FirebaseMessaging get messaging => _messaging ?? FirebaseMessaging.instance;
  FirebaseAnalytics get analytics => _analytics ?? FirebaseAnalytics.instance;
  FirebaseCrashlytics get crashlytics => _crashlytics ?? FirebaseCrashlytics.instance;

  // Private constructor
  FirebaseService._internal();

  // Factory constructor to return the same instance
  factory FirebaseService() => _instance;

  // Initialize Firebase
  static Future<void> initialize() async {
    try {
      // Initialize Firebase
      await Firebase.initializeApp();
      
      // Initialize services
      _instance._auth = FirebaseAuth.instance;
      _instance._firestore = FirebaseFirestore.instance;
      _instance._storage = FirebaseStorage.instance;
      _instance._messaging = FirebaseMessaging.instance;
      _instance._analytics = FirebaseAnalytics.instance;
      _instance._crashlytics = FirebaseCrashlytics.instance;
      
      // Enable offline persistence for Firestore
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      
      // Enable crashlytics in production
      await _instance._crashlytics?.setCrashlyticsCollectionEnabled(true);
      
      // Set up error handling
      FlutterError.onError = (errorDetails) {
        _instance._crashlytics?.recordFlutterError(errorDetails);
      };
      
      // Request notification permissions
      await _requestNotificationPermissions();
      
    } catch (e) {
      throw Exception('Failed to initialize Firebase: $e');
    }
  }
  
  static Future<void> _requestNotificationPermissions() async {
    final settings = await FirebaseService().messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');
    } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
      print('User granted provisional permission');
    } else {
      print('User declined or has not accepted permission');
    }
  }
  
  // Get current user ID
  static String? get currentUserId => _instance.auth.currentUser?.uid;
  
  // Check if user is logged in
  static bool get isLoggedIn => _instance.auth.currentUser != null;
  
  // Sign out
  static Future<void> signOut() async {
    await _instance.auth.signOut();
  }
  
  // Get current user document reference
  static DocumentReference<Map<String, dynamic>>? get currentUserDoc {
    final uid = currentUserId;
    return uid != null 
        ? _instance.firestore.collection('users').doc(uid)
        : null;
  }
  
  // Get current driver document reference
  static DocumentReference<Map<String, dynamic>>? get currentDriverDoc {
    final uid = currentUserId;
    return uid != null 
        ? _instance.firestore.collection('drivers').doc(uid)
        : null;
  }
}
