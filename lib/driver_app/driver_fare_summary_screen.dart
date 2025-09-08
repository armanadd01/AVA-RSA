import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DriverFareSummaryScreen extends StatefulWidget {
  final RideDetails rideDetails;

  const DriverFareSummaryScreen({
    Key? key,
    required this.rideDetails,
  }) : super(key: key);

  @override
  _DriverFareSummaryScreenState createState() => _DriverFareSummaryScreenState();
}

class _DriverFareSummaryScreenState extends State<DriverFareSummaryScreen> {
  bool _isSubmitting = false;

  Future<void> _completeTrip() async {
    setState(() {
      _isSubmitting = true;
    });

    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;
    
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => DriverRatingScreen(
          riderName: widget.rideDetails.riderName,
          rideId: widget.rideDetails.id,
        ),
      ),
    );
  }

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
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Trip Summary Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          // Total Fare
                          _buildFareRow(
                            'Total Fare',
                            '\$${widget.rideDetails.totalFare.toStringAsFixed(2)}',
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                          ),
                          const Divider(height: 32),
                          
                          // Earnings Breakdown
                          Text(
                            'Earnings Breakdown',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          _buildEarningsRow(
                            'Base Fare',
                            '\$${widget.rideDetails.baseFare.toStringAsFixed(2)}',
                          ),
                          _buildEarningsRow(
                            'Distance (${widget.rideDetails.distance.toStringAsFixed(1)} km)',
                            '\$${widget.rideDetails.distanceFare.toStringAsFixed(2)}',
                          ),
                          if (widget.rideDetails.surgeMultiplier > 1.0)
                            _buildEarningsRow(
                              'Surge (${widget.rideDetails.surgeMultiplier}x)',
                              '\$${(widget.rideDetails.baseFare * (widget.rideDetails.surgeMultiplier - 1)).toStringAsFixed(2)}',
                              isHighlighted: true,
                            ),
                          const Divider(height: 32),
                          
                          // Net Earnings
                          _buildFareRow(
                            'Your Earnings',
                            '\$${widget.rideDetails.driverEarnings.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Trip Details
                  Text(
                    'Trip Details',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    Icons.person,
                    'Rider',
                    widget.rideDetails.riderName,
                  ),
                  _buildDetailRow(
                    Icons.calendar_today,
                    'Date',
                    DateFormat('MMM d, y').format(widget.rideDetails.rideTime),
                  ),
                  _buildDetailRow(
                    Icons.access_time,
                    'Time',
                    DateFormat('h:mm a').format(widget.rideDetails.rideTime),
                  ),
                  _buildDetailRow(
                    Icons.phone,
                    'Rider Phone',
                    widget.rideDetails.riderPhone,
                    isClickable: true,
                    onTap: () {
                      // TODO: Implement call functionality
                    },
                  ),
                  
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          
          // Complete Trip Button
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
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _completeTrip,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Complete Trip',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFareRow(String label, String value, {TextStyle? style}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(
            value,
            style: style ?? const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsRow(String label, String value, {bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isHighlighted ? Colors.green : null,
              fontWeight: isHighlighted ? FontWeight.bold : null,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: isHighlighted ? Colors.green : null,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, 
      {bool isClickable = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: isClickable ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.grey[600]),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                color: isClickable ? Colors.blue : null,
                fontWeight: isClickable ? FontWeight.w500 : null,
              ),
            ),
            if (isClickable) ...[
              const SizedBox(width: 4),
              const Icon(Icons.phone, size: 18, color: Colors.blue),
            ],
          ],
        ),
      ),
    );
  }
}

class RideDetails {
  final String id;
  final String riderName;
  final String riderPhone;
  final String pickupAddress;
  final String destinationAddress;
  final double baseFare;
  final double distance; // in km
  final double distanceFare;
  final double driverEarnings;
  final double totalFare;
  final double surgeMultiplier;
  final DateTime rideTime;
  final double platformFee;

  const RideDetails({
    required this.id,
    required this.riderName,
    required this.riderPhone,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.baseFare,
    required this.distance,
    required this.distanceFare,
    required this.totalFare,
    this.surgeMultiplier = 1.0,
    DateTime? rideTime,
  }) : 
    rideTime = rideTime ?? DateTime.now(),
    platformFee = totalFare * 0.2, // 20% platform fee
    driverEarnings = totalFare * 0.8; // 80% driver earnings
}
