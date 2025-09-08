import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// A utility class for handling errors in a consistent way across the app
class ErrorUtils {
  /// Shows an error dialog with a message and a retry button
  static Future<void> showErrorDialog({
    required BuildContext context,
    required String message,
    String? title,
    VoidCallback? onRetry,
    bool isDismissible = true,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: isDismissible,
      builder: (BuildContext context) {
        return AlertDialog(
          title: title != null ? Text(title) : null,
          content: Text(message),
          actions: <Widget>[
            if (isDismissible)
              TextButton(
                child: const Text('DISMISS'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            if (onRetry != null)
              TextButton(
                child: const Text('RETRY'),
                onPressed: () {
                  Navigator.of(context).pop();
                  onRetry();
                },
              ),
          ],
        );
      },
    );
  }

  /// Shows a snackbar with an error message
  static void showErrorSnackBar({
    required BuildContext context,
    required String message,
    Duration duration = const Duration(seconds: 4),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: duration,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'DISMISS',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  /// Logs an error to Crashlytics and console
  static Future<void> logError(
    dynamic error,
    StackTrace stackTrace, {
    String? message,
    bool fatal = false,
  }) async {
    // Log to console
    debugPrint('ERROR: ${message ?? 'An error occurred'}: $error');
    debugPrint(stackTrace.toString());

    // Log to Crashlytics
    await FirebaseCrashlytics.instance.recordError(
      error,
      stackTrace,
      reason: message,
      fatal: fatal,
    );
  }

  /// Handles network errors and shows appropriate UI
  static void handleNetworkError(
    BuildContext context,
    dynamic error,
    StackTrace stackTrace, {
    String? message,
    VoidCallback? onRetry,
  }) {
    logError(error, stackTrace, message: message);
    
    String errorMessage = message ?? 'An error occurred';
    
    // Handle specific error types
    if (error.toString().contains('SocketException') ||
        error.toString().contains('Connection failed')) {
      errorMessage = 'No internet connection. Please check your connection and try again.';
    } else if (error.toString().contains('TimeoutException')) {
      errorMessage = 'Request timed out. Please try again.';
    } else if (error.toString().contains('404')) {
      errorMessage = 'Resource not found. Please try again later.';
    } else if (error.toString().contains('401') || error.toString().contains('403')) {
      errorMessage = 'Authentication failed. Please log in again.';
      // TODO: Handle logout
    }
    
    // Show error UI
    if (context.mounted) {
      showErrorDialog(
        context: context,
        message: errorMessage,
        title: 'Error',
        onRetry: onRetry,
      );
    }
  }
}

/// A widget that shows an error message and a retry button
class ErrorRetryWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final IconData? icon;
  final String? buttonText;

  const ErrorRetryWidget({
    Key? key,
    required this.message,
    required this.onRetry,
    this.icon,
    this.buttonText = 'Retry',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(buttonText!), // Non-null because of default value
            ),
          ],
        ),
      ),
    );
  }
}

/// A ConsumerWidget that shows an error state
class ErrorConsumerWidget extends ConsumerWidget {
  final AsyncValue<dynamic> value;
  final Widget Function(dynamic data) builder;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final Widget? loadingWidget;

  const ErrorConsumerWidget({
    Key? key,
    required this.value,
    required this.builder,
    this.errorMessage,
    this.onRetry,
    this.loadingWidget,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return value.when(
      data: (data) => builder(data),
      loading: () =>
          loadingWidget ??
          const Center(
            child: CircularProgressIndicator(),
          ),
      error: (error, stackTrace) {
        // Log the error
        ErrorUtils.logError(error, stackTrace);
        
        // Show error UI
        return ErrorRetryWidget(
          message: errorMessage ?? 'Failed to load data',
          onRetry: onRetry ?? () => ref.refresh(value as dynamic),
        );
      },
    );
  }
}
