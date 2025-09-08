import 'dart:async';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:ava/driver_app/driver_home_screen.dart';
import 'package:ava/rider_app/rider_login_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uni_links/uni_links.dart';
import 'package:uni_links/uni_links.dart' as uni_links;

import 'common/splash_screen.dart';
import 'services/firebase_service.dart';
import 'services/notification_service.dart';

// Firebase configuration
const firebaseConfig = FirebaseOptions(
  apiKey: "AIzaSyD30XrRWSIrQNnnT289O0IBNztF_wiFGVo",
  authDomain: "ava-rideshare.firebaseapp.com",
  projectId: "ava-rideshare",
  storageBucket: "ava-rideshare.appspot.com",
  messagingSenderId: "320540081851",
  appId: "1:320540081851:android:2633baf97f9c68294fb39e",
  measurementId: "G-8XYXV345QN"
);

Future<void> main() async {
  // 1. Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // 2. Initialize Firebase
    await _initializeFirebase();
    
    // 3. Initialize Firebase services
    await FirebaseService.initialize();
    
    // 4. Set up error handling
    _setupErrorHandling();
    
    // 5. Initialize notification service
    await NotificationService.initialize();
    
    // 6. Handle deep links
    await _initUniLinks();
    
    // 7. Run the app
    runApp(
      const ProviderScope(
        child: MyApp(),
      ),
    );
  } catch (error, stackTrace) {
    _handleStartupError(error, stackTrace);
  }
}

Future<void> _initializeFirebase() async {
  try {
    // Initialize Firebase
    if (kIsWeb) {
      await Firebase.initializeApp(
        options: firebaseConfig,
      );
    } else {
      await Firebase.initializeApp();
    }
    
    // Initialize Firebase Analytics only if not on web
    if (!kIsWeb) {
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
    }
    
    // Initialize Firestore
    final firestore = FirebaseFirestore.instance;
    
    // For web platform, we don't need to set settings explicitly
    if (!kIsWeb) {
      // Only set settings for non-web platforms
      firestore.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
    }
    
    // Make a dummy query to ensure Firestore is initialized
    try {
      await firestore.collection('_dummy').limit(1).get();
    } catch (e) {
      // Ignore errors from the dummy query
    }
    
    debugPrint('Firebase initialized successfully');
  } catch (e, stack) {
    debugPrint('Failed to initialize Firebase: $e');
    debugPrint('Stack trace: $stack');
    rethrow;
  }
}

void _setupErrorHandling() {
  // Handle Flutter framework errors
  FlutterError.onError = (details) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    debugPrint('Flutter Error: ${details.exception}\n${details.stack}');
  };
  
  // Handle uncaught asynchronous errors
  ui.PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    debugPrint('Uncaught Error: $error\n$stack');
    return true;
  };
  
  // Handle Dart errors
  Isolate.current.addErrorListener(RawReceivePort((pair) async {
    final List<dynamic> errorAndStacktrace = pair as List<dynamic>;
    await FirebaseCrashlytics.instance.recordError(
      errorAndStacktrace.first,
      errorAndStacktrace.last as StackTrace,
      fatal: true,
    );
  }).sendPort);
}

void _handleStartupError(dynamic error, StackTrace stackTrace) {
  debugPrint('Fatal error during app initialization: $error');
  debugPrint('Stack trace: $stackTrace');
  
  // Record the error to Crashlytics
  FirebaseCrashlytics.instance.recordError(error, stackTrace, fatal: true);
  
  // Show error UI
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 64),
              const SizedBox(height: 16),
              const Text(
                'Failed to initialize the app',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => main(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// Initialize deep links with comprehensive error handling
Future<void> _initUniLinks() async {
  try {
    // Request notification permissions if needed
    await NotificationService.initialize();
    
    // Handle initial link if app was opened from a link
    final initialLink = await uni_links.getInitialLink().catchError((error) {
      debugPrint('Error getting initial link: $error');
      return null;
    });
    
    if (initialLink != null) {
      debugPrint('Initial link detected: $initialLink');
      await _handleDeepLink(Uri.parse(initialLink));
    }
    
    // Listen for incoming links while the app is running
    final subscription = uni_links.linkStream.listen(
      (String? link) async {
        if (link != null) {
          debugPrint('Incoming link: $link');
          await _handleDeepLink(Uri.parse(link));
        }
      },
      onError: (error) {
        debugPrint('Error in link stream: $error');
        FirebaseCrashlytics.instance.recordError(
          error,
          StackTrace.current,
          reason: 'Error in link stream',
        );
      },
      cancelOnError: false,
    );
    
    // Store the subscription to dispose it later if needed
    // Note: In a real app, you might want to manage this subscription properly
    
  } on PlatformException catch (e) {
    final errorMsg = 'PlatformException in _initUniLinks: $e';
    debugPrint(errorMsg);
    FirebaseCrashlytics.instance.recordError(e, StackTrace.current, reason: errorMsg);
  } catch (e, stack) {
    final errorMsg = 'Unexpected error in _initUniLinks: $e';
    debugPrint('$errorMsg\n$stack');
    FirebaseCrashlytics.instance.recordError(e, stack, reason: errorMsg);
  }
}

/// Handles incoming deep links
/// 
/// This method processes different types of deep links and routes the user
/// to the appropriate screen based on the URI structure.
Future<void> _handleDeepLink(Uri uri) async {
  try {
    debugPrint('Processing deep link: $uri');
    
    // Log the deep link for analytics
    await FirebaseAnalytics.instance.logEvent(
      name: 'deep_link_received',
      parameters: {
        'url': uri.toString(),
        'host': uri.host,
        'path': uri.path,
        'query': uri.query,
      },
    );
    
    // Handle different deep link types
    switch (uri.host) {
      case 'payment-callback':
        await _handlePaymentCallback(uri);
        break;
      case 'reset-password':
        await _handlePasswordReset(uri);
        break;
      case 'verify-email':
        await _handleEmailVerification(uri);
        break;
      default:
        debugPrint('Unhandled deep link host: ${uri.host}');
    }
  } catch (e, stack) {
    final errorMsg = 'Error handling deep link: $e';
    debugPrint('$errorMsg\n$stack');
    FirebaseCrashlytics.instance.recordError(
      e,
      stack,
      reason: 'Error in _handleDeepLink for URI: $uri',
      fatal: false,
    );
  }
}

/// Handles payment callback deep links
Future<void> _handlePaymentCallback(Uri uri) async {
  final paymentId = uri.queryParameters['paymentID'];
  final status = uri.queryParameters['status'];
  final amount = uri.queryParameters['amount'];
  
  debugPrint('Payment callback - ID: $paymentId, Status: $status, Amount: $amount');
  
  // Log the payment event
  await FirebaseAnalytics.instance.logEvent(
    name: 'payment_callback',
    parameters: {
      'payment_id': paymentId,
      'status': status,
      'amount': amount,
    },
  );
  
  // TODO: Implement payment status handling logic
  // This might involve:
  // 1. Updating the payment status in Firestore
  // 2. Showing a success/failure message to the user
  // 3. Navigating to the appropriate screen
  
  // Example: Show a snackbar with the payment status
  // if (context.mounted) {
  //   ScaffoldMessenger.of(context).showSnackBar(
  //     SnackBar(content: Text('Payment $status')),
  //   );
  // }
}

/// Handles password reset deep links
Future<void> _handlePasswordReset(Uri uri) async {
  final code = uri.queryParameters['oobCode'];
  final mode = uri.queryParameters['mode'];
  
  debugPrint('Password reset - Mode: $mode, Code: $code');
  
  // TODO: Implement password reset logic
  // This would typically involve:
  // 1. Verifying the reset code
  // 2. Showing a password reset form
  // 3. Updating the password using Firebase Auth
}

/// Handles email verification deep links
Future<void> _handleEmailVerification(Uri uri) async {
  final code = uri.queryParameters['oobCode'];
  final mode = uri.queryParameters['mode'];
  
  debugPrint('Email verification - Mode: $mode, Code: $code');
  
  // TODO: Implement email verification logic
  // This would typically involve:
  // 1. Verifying the email using the code
  // 2. Updating the user's email verification status
  // 3. Showing a success message
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AVA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A73E8),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      // Add this for better error handling
      builder: (context, child) {
        ErrorWidget.builder = (FlutterErrorDetails errorDetails) {
          return Scaffold(
            body: Center(
              child: Text(
                'Something went wrong!\n${errorDetails.exception}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        };
        return child!;
      },
    );
  }
}

// AppLauncher has been replaced with SplashScreen