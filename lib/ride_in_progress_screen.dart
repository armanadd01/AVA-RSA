import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:ava/common/sos_button.dart';

class RideDetails {
  final String pickupAddress;
  final String destinationAddress;
  final double fare;
  final int estimatedDuration; // in minutes
  final String vehicleNumber;
  final String vehicleModel;
  final String vehicleColor;
  final String? driverName;
  final double? driverRating;
  final String? driverImage;
  final String? riderName;
  final double? riderRating;
  final LatLng pickupLocation;
  final LatLng destinationLocation;

  const RideDetails({
    required this.pickupAddress,
    required this.destinationAddress,
    required this.fare,
    required this.estimatedDuration,
    required this.vehicleNumber,
    required this.vehicleModel,
    required this.vehicleColor,
    this.driverName,
    this.driverRating,
    this.driverImage,
    this.riderName,
    this.riderRating,
    required this.pickupLocation,
    required this.destinationLocation,
  });
}

class RideInProgressScreen extends StatefulWidget {
  final bool isDriver;
  final RideDetails rideDetails;

  const RideInProgressScreen({
    Key? key,
    required this.isDriver,
    required this.rideDetails,
  }) : super(key: key);

  @override
  _RideInProgressScreenState createState() => _RideInProgressScreenState();
}

class _RideInProgressScreenState extends State<RideInProgressScreen> {
  late GoogleMapController _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  final Completer<GoogleMapController> _controller = Completer();
  Timer? _locationUpdateTimer;
  LatLng _currentVehiclePosition = const LatLng(23.8103, 90.4125); // Initial position
  int _elapsedMinutes = 0;
  bool _isRideEnding = false;
  final double _zoomLevel = 15.0;

  // Simulated route points (in a real app, you'd get these from a directions API)
  List<LatLng> _routePoints = [];
  int _currentRoutePoint = 0;

  @override
  void initState() {
    super.initState();
    _initializeMap();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  void _initializeMap() async {
    // Generate a simple straight-line route for simulation
    _routePoints = _generateRoutePoints(
      widget.rideDetails.pickupLocation,
      widget.rideDetails.destinationLocation,
    );
    _currentVehiclePosition = widget.rideDetails.pickupLocation;

    // Set up markers
    _updateMarkers();
    _updatePolylines();
  }

  List<LatLng> _generateRoutePoints(LatLng origin, LatLng destination) {
    // This is a simplified version - in a real app, use a directions API
    final List<LatLng> points = [origin];
    
    // Generate intermediate points (5 points between origin and destination)
    for (int i = 1; i <= 5; i++) {
      final double lat = origin.latitude + (destination.latitude - origin.latitude) * (i / 5);
      final double lng = origin.longitude + (destination.longitude - origin.longitude) * (i / 5);
      points.add(LatLng(lat, lng));
    }
    
    points.add(destination);
    return points;
  }

  void _startLocationUpdates() {
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_currentRoutePoint < _routePoints.length - 1) {
        setState(() {
          _currentRoutePoint++;
          _currentVehiclePosition = _routePoints[_currentRoutePoint];
          _updateMarkers();
          _updateCameraPosition();
          _elapsedMinutes++;
        });
      } else {
        // Reached destination
        timer.cancel();
      }
    });
  }

  void _updateMarkers() {
    _markers.clear();
    
    // Add vehicle marker
    _markers.add(
      Marker(
        markerId: const MarkerId('vehicle'),
        position: _currentVehiclePosition,
        icon: BitmapDescriptor.defaultMarkerWithHue(
          widget.isDriver ? BitmapDescriptor.hueBlue : BitmapDescriptor.hueGreen,
        ),
        infoWindow: InfoWindow(
          title: widget.isDriver ? 'Your Location' : 'Your Driver',
          snippet: '${widget.rideDetails.vehicleModel} • ${widget.rideDetails.vehicleNumber}',
        ),
      ),
    );

    // Add pickup and destination markers
    _markers.add(
      Marker(
        markerId: const MarkerId('pickup'),
        position: widget.rideDetails.pickupLocation,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Pickup Location'),
      ),
    );

    _markers.add(
      Marker(
        markerId: const MarkerId('destination'),
        position: widget.rideDetails.destinationLocation,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(title: 'Destination'),
      ),
    );
  }

  void _updatePolylines() {
    _polylines.clear();
    
    if (_routePoints.length > 1) {
      _polylines.add(
        Polyline(
          polylineId: const PolylineId('route'),
          points: _routePoints,
          color: Colors.blue,
          width: 5,
          startCap: Cap.roundCap,
          endCap: Cap.buttCap,
        ),
      );
    }
  }

  void _updateCameraPosition() {
    _mapController.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: _currentVehiclePosition,
          zoom: _zoomLevel,
        ),
      ),
    );
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _controller.complete(controller);
    _updateCameraPosition();
  }

  void _endRide() {
    if (_isRideEnding) return;
    
    setState(() => _isRideEnding = true);
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('End Ride'),
        content: const Text('Are you sure you want to end this ride?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _isRideEnding = false);
            },
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context, true); // Return true to indicate ride ended
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('END RIDE'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final remainingTime = widget.rideDetails.estimatedDuration - _elapsedMinutes;
    
    return Scaffold(
      body: Stack(
        children: [
          // Map View
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: CameraPosition(
              target: widget.rideDetails.pickupLocation,
              zoom: _zoomLevel,
            ),
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: true,
            mapToolbarEnabled: false,
          ),

          // Top App Bar
          Positioned(
            top: MediaQuery.of(context).padding.top,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.white,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isDriver ? 'Ride in Progress' : 'Your Driver is Coming',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'ETA: ${remainingTime > 0 ? '$remainingTime min' : 'Arriving now'}',
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!widget.isDriver)
                    IconButton(
                      icon: const Icon(Icons.emergency, color: Colors.red),
                      onPressed: () {
                        // Handle emergency
                      },
                    ),
                ],
              ),
            ),
          ),

          // Bottom Sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User/Delivery Info
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Avatar
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.isDriver ? Icons.person : Icons.delivery_dining,
                          color: theme.primaryColor,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.isDriver 
                                  ? '${widget.rideDetails.riderName ?? 'Rider'}' 
                                  : '${widget.rideDetails.driverName ?? 'Your Driver'}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${widget.isDriver ? widget.rideDetails.riderRating ?? '5.0' : widget.rideDetails.driverRating ?? '5.0'}',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    widget.rideDetails.vehicleNumber,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.rideDetails.vehicleColor} ${widget.rideDetails.vehicleModel}',
                              style: const TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      if (!widget.isDriver)
                        IconButton(
                          icon: const Icon(Icons.phone, color: Colors.green),
                          onPressed: () {
                            // Handle call
                          },
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  
                  // Ride Progress
                  Row(
                    children: [
                      // Pickup Dot
                      Column(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: Colors.grey[300],
                            margin: const EdgeInsets.symmetric(vertical: 2),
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
                              'Picked up from',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            Text(
                              widget.rideDetails.pickupAddress,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Dropping at',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            Text(
                              widget.rideDetails.destinationAddress,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Action Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: widget.isDriver ? _endRide : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.isDriver ? Colors.red : Colors.grey[300],
                        foregroundColor: widget.isDriver ? Colors.white : Colors.grey[600],
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isRideEnding
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              widget.isDriver ? 'END RIDE' : 'EN ROUTE',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            // SOS Button
            const SOSButton(
              bottomMargin: 100, // Position above the bottom navigation
              rightMargin: 20,
              size: 56,
            ),
          ],
        ),
      ),
    );
  }
}
