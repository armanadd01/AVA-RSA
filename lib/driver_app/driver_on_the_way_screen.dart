import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class DriverOnTheWayScreen extends StatefulWidget {
  const DriverOnTheWayScreen({Key? key}) : super(key: key);

  @override
  _DriverOnTheWayScreenState createState() => _DriverOnTheWayScreenState();
}

class _DriverOnTheWayScreenState extends State<DriverOnTheWayScreen> {
  late GoogleMapController _mapController;
  final LatLng _riderLocation = const LatLng(23.8103, 90.4125); // Dhaka coordinates
  final LatLng _driverLocation = const LatLng(23.8150, 90.4150); // Nearby location

  @override
  void initState() {
    super.initState();
    // Simulate driver moving towards the rider
    Future.delayed(const Duration(seconds: 1), _updateDriverLocation);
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
            _riderLocation.latitude - 0.01,
            _riderLocation.longitude - 0.01,
          ),
          northeast: LatLng(
            _riderLocation.latitude + 0.01,
            _riderLocation.longitude + 0.01,
          ),
        ),
        50.0, // padding
      ),
    );
  }

  void _updateDriverLocation() {
    // Simulate driver moving towards the rider
    if (mounted) {
      setState(() {
        // Move driver 10% closer to the rider
        _driverLocation.latitude += (_riderLocation.latitude - _driverLocation.latitude) * 0.1;
        _driverLocation.longitude += (_riderLocation.longitude - _driverLocation.longitude) * 0.1;
      });

      // Continue updating until driver is very close to rider
      if ((_driverLocation.latitude - _riderLocation.latitude).abs() > 0.0001 ||
          (_driverLocation.longitude - _riderLocation.longitude).abs() > 0.0001) {
        Future.delayed(const Duration(seconds: 1), _updateDriverLocation);
      }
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
              target: _riderLocation,
              zoom: 15.0,
            ),
            markers: {
              Marker(
                markerId: const MarkerId('rider'),
                position: _riderLocation,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
                infoWindow: const InfoWindow(title: 'Rider Location'),
              ),
              Marker(
                markerId: const MarkerId('driver'),
                position: _driverLocation,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
                rotation: 45.0, // Indicate direction
                infoWindow: const InfoWindow(title: 'Your Location'),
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
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'John D.",',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '5.0 ⭐ (120 rides)',
                          style: TextStyle(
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
                  // ETA and Distance
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoItem(
                        icon: Icons.access_time,
                        title: 'ETA',
                        value: '5 min',
                      ),
                      _buildInfoItem(
                        icon: Icons.directions_car,
                        title: 'Distance',
                        value: '2.5 km',
                      ),
                      _buildInfoItem(
                        icon: Icons.monetization_on_outlined,
                        title: 'Fare',
                        value: '\$5.20',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Cancel Ride Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        // Show confirmation dialog
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Cancel Ride'),
                            content: const Text('Are you sure you want to cancel this ride?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('No'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context); // Close dialog
                                  Navigator.pop(context); // Go back to previous screen
                                },
                                child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(color: Colors.grey[300]!),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel Ride',
                        style: TextStyle(
                          color: Colors.red,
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

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue, size: 24),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}
