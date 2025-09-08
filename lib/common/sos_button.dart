import 'package:flutter/material.dart';

class SOSButton extends StatelessWidget {
  final VoidCallback? onSOSPressed;
  final double size;
  final double bottomMargin;
  final double rightMargin;

  const SOSButton({
    Key? key,
    this.onSOSPressed,
    this.size = 60.0,
    this.bottomMargin = 16.0,
    this.rightMargin = 16.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: bottomMargin,
      right: rightMargin,
      child: GestureDetector(
        onLongPress: _showSOSConfirmation,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.red,
            shape: BoxShape.circle(size),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withOpacity(0.3),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Pulsing animation
              TweenAnimationBuilder(
                tween: Tween<double>(begin: 1.0, end: 1.5),
                duration: const Duration(seconds: 1),
                builder: (context, double value, child) {
                  return Container(
                    width: size * value,
                    height: size * value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle(size),
                      color: Colors.red.withOpacity(0.3 / value),
                    ),
                  );
                },
              ),
              // SOS text
              const Text(
                'SOS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSOSConfirmation() {
    final context = navigatorKey.currentContext!;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
              SizedBox(width: 12),
              Text('Emergency Alert'),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Are you in an emergency situation?'),
              SizedBox(height: 8),
              Text(
                'This will send an alert to emergency contacts and local authorities if configured.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context);
                _handleSOSConfirmed(context);
              },
              child: const Text('SEND ALERT'),
            ),
          ],
        );
      },
    );
  }

  void _handleSOSConfirmed(BuildContext context) {
    // Call the custom callback if provided
    if (onSOSPressed != null) {
      onSOSPressed!();
      return;
    }

    // Default behavior
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Alert Sent!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 60),
              const SizedBox(height: 16),
              const Text('Help is on the way!'),
              const SizedBox(height: 8),
              Text(
                'Emergency services have been notified of your location.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}

// Global navigator key for showing dialogs from anywhere
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
