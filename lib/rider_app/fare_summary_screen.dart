import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RideDetails {
  final String pickupAddress;
  final String destinationAddress;
  final double baseFare;
  final double distance;
  final int duration; // in minutes
  final double surgeMultiplier;
  final String paymentMethod;
  final DateTime rideTime;

  const RideDetails({
    required this.pickupAddress,
    required this.destinationAddress,
    required this.baseFare,
    required this.distance,
    required this.duration,
    this.surgeMultiplier = 1.0,
    this.paymentMethod = 'Credit Card',
    DateTime? rideTime,
  }) : rideTime = rideTime ?? DateTime.now();

  double get totalFare => (baseFare * surgeMultiplier);
  double get distanceInKm => distance;
  String get formattedTime => '${duration ~/ 60}h ${duration % 60}m';
  String get formattedDate => DateFormat('MMM d, y • h:mm a').format(rideTime);
}

class FareSummaryScreen extends StatelessWidget {
  final RideDetails rideDetails;

  const FareSummaryScreen({
    Key? key,
    required this.rideDetails,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fare Summary'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Map Preview (Placeholder)
          Container(
            height: 160,
            width: double.infinity,
            color: Colors.grey[200],
            child: const Center(
              child: Icon(Icons.map, size: 48, color: Colors.grey),
            ),
          ),
          
          // Trip Details
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Route Points
                _buildRoutePoint(
                  Icons.location_on,
                  Colors.red,
                  rideDetails.pickupAddress,
                  'Pickup',
                ),
                const SizedBox(height: 8),
                _buildRoutePoint(
                  Icons.flag,
                  Colors.green,
                  rideDetails.destinationAddress,
                  'Drop-off',
                ),
                const Divider(height: 40),
                
                // Trip Summary
                Text('Trip Summary', style: textTheme.titleMedium),
                const SizedBox(height: 16),
                
                _buildSummaryRow('Base Fare', '\$${rideDetails.baseFare.toStringAsFixed(2)}'),
                _buildSummaryRow('Distance', '${rideDetails.distanceInKm.toStringAsFixed(1)} km'),
                _buildSummaryRow('Duration', rideDetails.formattedTime),
                if (rideDetails.surgeMultiplier > 1.0)
                  _buildSummaryRow(
                    'Surge (${rideDetails.surgeMultiplier}x)',
                    '\$${(rideDetails.baseFare * (rideDetails.surgeMultiplier - 1)).toStringAsFixed(2)}',
                  ),
                const Divider(height: 40),
                
                // Total Fare
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total', style: textTheme.titleLarge),
                    Text(
                      '\$${rideDetails.totalFare.toStringAsFixed(2)}',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Paid with ${rideDetails.paymentMethod} • ${rideDetails.formattedDate}',
                  style: textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          
          const Spacer(),
          
          // Payment Button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PaymentScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Pay Now',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoutePoint(IconData icon, Color color, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(right: 12, top: 2),
          child: Icon(icon, color: color, size: 20),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[700])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// Payment Screen (Placeholder)
class PaymentScreen extends StatelessWidget {
  const PaymentScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: const Center(
        child: Text(
          'Payment Processing...',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
