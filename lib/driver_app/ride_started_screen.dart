import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class RideStartedScreen extends StatefulWidget {
  final LatLng pickupLocation;
  final LatLng destination;
  final String riderName;
  final String riderRating;
  final String estimatedFare;
  final String estimatedDuration;

  const RideStartedScreen({
    Key? key,
    required this.pickupLocation,
    required this.destination,
    this.riderName = 'John D.',
    this.riderRating = '4.9 ⭐ (120 rides)',
    this.estimatedFare = '\$12.50',
    this.estimatedDuration = '15 min',
  }) : super(key: key);

  @override
  _RideStartedScreenState createState() => _RideStartedScreenState();
}

class _RideStartedScreenState extends State<RideStartedScreen> {
  late GoogleMapController _mapController;
  LatLng _currentLocation = const LatLng(23.8125, 90.4135); // Initial driver location
  bool _isRideCompleted = false;

  @override
  void initState() {
    super.initState();
    // Simulate driver moving towards destination
    _simulateRideProgress();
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
            _currentLocation.latitude - 0.01,
            _currentLocation.longitude - 0.01,
          ),
          northeast: LatLng(
            _currentLocation.latitude + 0.01,
            _currentLocation.longitude + 0.01,
          ),
        ),
        50.0, // padding
      ),
    );
  }

  void _simulateRideProgress() {
    // Simulate driver moving towards destination
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          // Move 10% closer to destination
          _currentLocation = LatLng(
            _currentLocation.latitude + (widget.destination.latitude - _currentLocation.latitude) * 0.1,
            _currentLocation.longitude + (widget.destination.longitude - _currentLocation.longitude) * 0.1,
          );
        });

        // If not at destination, continue moving
        if ((_currentLocation.latitude - widget.destination.latitude).abs() > 0.0001 ||
            (_currentLocation.longitude - widget.destination.longitude).abs() > 0.0001) {
          _simulateRideProgress();
        } else {
          setState(() {
            _isRideCompleted = true;
          });
        }
      }
    });
  }

  void _completeRide() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Complete Ride'),
        content: const Text('Has the passenger been dropped off at the destination?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to ride completion screen (you can create this)
              // Navigator.pushReplacement(...);
            },
            child: const Text('Yes, Complete', style: TextStyle(color: Colors.green)),
          ),
        ],
      ),
    );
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
              target: _currentLocation,
              zoom: 15.0,
            ),
            markers: {
              Marker(
                markerId: const MarkerId('pickup'),
                position: widget.pickupLocation,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
              ),
              Marker(
                markerId: const MarkerId('destination'),
                position: widget.destination,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
              ),
              Marker(
                markerId: const MarkerId('driver'),
                position: _currentLocation,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
                rotation: 45.0, // Indicate direction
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
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),

          // Rider Info Card
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                margin: const EdgeInsets.symmetric(horizontal: 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Rider Avatar
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person,
                        size: 30,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Rider Info
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.riderName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          widget.riderRating,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    // Call Button
                    IconButton(
                      icon: const Icon(Icons.phone, color: Colors.green),
                      onPressed: () {
                        // Implement call functionality
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Action Bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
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
              child: Column(
                children: [
                  // Ride Progress
                  LinearProgressIndicator(
                    value: _calculateProgress(),
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _isRideCompleted ? Colors.green : theme.primaryColor,
                    ),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 16),
                  
                  // Ride Info
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoItem(
                        icon: Icons.location_on,
                        title: 'Pickup',
                        value: 'Reached',
                        color: Colors.green,
                      ),
                      _buildInfoItem(
                        icon: Icons.flag,
                        title: 'Destination',
                        value: _isRideCompleted ? 'Reached' : '${_calculateDistance().toStringAsFixed(1)} km',
                        color: _isRideCompleted ? Colors.green : Colors.grey,
                      ),
                      _buildInfoItem(
                        icon: Icons.monetization_on_outlined,
                        title: 'Fare',
                        value: widget.estimatedFare,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  
                  // Complete Ride Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isRideCompleted ? _completeRide : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isRideCompleted ? Colors.green : Colors.grey,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isRideCompleted ? 'Complete Ride' : 'Driving to Destination',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _calculateProgress() {
    if (_isRideCompleted) return 1.0;
    
    final totalDistance = _calculateDistance(
      widget.pickupLocation.latitude,
      widget.pickupLocation.longitude,
      widget.destination.latitude,
      widget.destination.longitude,
    );
    
    final currentDistance = _calculateDistance(
      _currentLocation.latitude,
      _currentLocation.longitude,
      widget.destination.latitude,
      widget.destination.longitude,
    );
    
    return (totalDistance - currentDistance) / totalDistance;
  }

  double _calculateDistance([double? lat1, double? lon1, double? lat2, double? lon2]) {
    // Simple distance calculation (not accurate for long distances)
    lat1 ??= _currentLocation.latitude;
    lon1 ??= _currentLocation.longitude;
    lat2 ??= widget.destination.latitude;
    lon2 ??= widget.destination.longitude;
    
    return (lat2 - lat1) * (lat2 - lat1) + (lon2 - lon1) * (lon2 - lon1);
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String value,
    Color? color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color ?? Colors.blue, size: 24),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: color ?? Colors.grey,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: color ?? Colors.black87,
          ),
        ),
      ],
    );
  }
}
