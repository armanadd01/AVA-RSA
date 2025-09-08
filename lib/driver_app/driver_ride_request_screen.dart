import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class RideRequest {
  final String id;
  final LatLng pickupLocation;
  final LatLng destination;
  final String pickupAddress;
  final String destinationAddress;
  final double estimatedFare;
  final int estimatedDuration;

  const RideRequest({
    required this.id,
    required this.pickupLocation,
    required this.destination,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.estimatedFare,
    required this.estimatedDuration,
  });
}

class DriverRideRequestScreen extends StatefulWidget {
  final RideRequest rideRequest;
  
  const DriverRideRequestScreen({
    Key? key,
    required this.rideRequest,
  }) : super(key: key);

  @override
  _DriverRideRequestScreenState createState() => _DriverRideRequestScreenState();
}

class _DriverRideRequestScreenState extends State<DriverRideRequestScreen> {
  late GoogleMapController _mapController;
  Timer? _timeoutTimer;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Set a 30-second timeout
    _timeoutTimer = Timer(const Duration(seconds: 30), _onTimeout);
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _centerMap();
  }

  void _centerMap() {
    _mapController.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            widget.rideRequest.pickupLocation.latitude - 0.01,
            widget.rideRequest.pickupLocation.longitude - 0.01,
          ),
          northeast: LatLng(
            widget.rideRequest.pickupLocation.latitude + 0.01,
            widget.rideRequest.pickupLocation.longitude + 0.01,
          ),
        ),
        50.0, // padding
      ),
    );
  }

  void _onAccept() {
    setState(() => _isLoading = true);
    _timeoutTimer?.cancel();
    
    // Simulate API call delay
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const DriverOnTheWayScreen(),
        ),
      );
    });
  }

  void _onReject() {
    Navigator.of(context).pop(false);
  }

  void _onTimeout() {
    if (mounted) {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // Map View
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: CameraPosition(
              target: widget.rideRequest.pickupLocation,
              zoom: 15.0,
            ),
            markers: {
              Marker(
                markerId: const MarkerId('pickup'),
                position: widget.rideRequest.pickupLocation,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
              ),
              Marker(
                markerId: const MarkerId('destination'),
                position: widget.rideRequest.destination,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
              ),
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
          ),

          // Header with Back Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle(24.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black87),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
          ),

          // Ride Details Card
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ride Info
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Pickup Dot
                      Column(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: theme.primaryColor,
                              shape: BoxShape.circular(6),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 32,
                            color: Colors.grey[300],
                            margin: const EdgeInsets.symmetric(vertical: 4),
                          ),
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      // Addresses
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pickup: ${widget.rideRequest.pickupAddress}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Drop-off: ${widget.rideRequest.destinationAddress}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const Divider(height: 32),

                  // Fare and Time
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildInfoChip(
                        icon: Icons.monetization_on_outlined,
                        text: '\$${widget.rideRequest.estimatedFare.toStringAsFixed(2)}',
                      ),
                      _buildInfoChip(
                        icon: Icons.access_time,
                        text: '${widget.rideRequest.estimatedDuration} min',
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      // Reject Button
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _onReject,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: BorderSide(color: Colors.red[400]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Reject',
                            style: TextStyle(
                              color: Colors.red[400],
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Accept Button
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _onAccept,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Text(
                                  'Accept',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Timeout Indicator
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: TweenAnimationBuilder(
                tween: Tween(begin: 30.0, end: 0.0),
                duration: const Duration(seconds: 30),
                builder: (context, double value, child) {
                  return LinearProgressIndicator(
                    value: 1 - (value / 30),
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      value > 10 ? theme.primaryColor : Colors.red,
                    ),
                    minHeight: 4,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: Colors.grey[800],
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
