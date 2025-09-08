import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:async';

class RiderHomeScreen extends StatefulWidget {
  const RiderHomeScreen({super.key});

  @override
  State<RiderHomeScreen> createState() => _RiderHomeScreenState();
}

class _RiderHomeScreenState extends State<RiderHomeScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  static const LatLng _initialPosition = LatLng(37.7749, -122.4194); // Default to San Francisco
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  final TextEditingController _destinationController = TextEditingController();
  LatLng? _currentPosition;
  LatLng? _destination;
  bool _isLoading = true;
  bool _isDestinationSelected = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are disabled
      return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error('Location permissions are permanently denied');
    }

    // Get current position
    Position position = await Geolocator.getCurrentPosition();
    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
      _isLoading = false;
    });

    // Add marker for current location
    _addMarker(_currentPosition!, 'pickup', 'Your Location');
    
    // Add nearby driver markers (placeholder data)
    _addNearbyDrivers(_currentPosition!);
    
    // Move camera to current location
    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: _currentPosition!,
          zoom: 15.0,
        ),
      ),
    );
  }

  void _addMarker(LatLng position, String id, String info) {
    setState(() {
      _markers.add(
        Marker(
          markerId: MarkerId(id),
          position: position,
          infoWindow: InfoWindow(title: info),
          icon: id == 'pickup' 
              ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue)
              : id == 'destination'
                  ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed)
                  : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ),
      );
    });
  }

  void _addNearbyDrivers(LatLng center) {
    // Add some random driver locations near the user (placeholder data)
    final random = _currentPosition!;
    const double offset = 0.01; // Small offset for demo purposes
    
    _addMarker(
      LatLng(random.latitude + offset, random.longitude + offset),
      'driver1',
      'Driver 1',
    );
    
    _addMarker(
      LatLng(random.latitude - offset, random.longitude + offset * 2),
      'driver2',
      'Driver 2',
    );
    
    _addMarker(
      LatLng(random.latitude + offset * 2, random.longitude - offset),
      'driver3',
      'Driver 3',
    );
  }

  Future<void> _onMapCreated(GoogleMapController controller) async {
    _controller.complete(controller);
  }

  void _onDestinationSelected() {
    if (_destinationController.text.isNotEmpty) {
      // In a real app, this would geocode the address
      // For now, we'll just use a location near the current position
      if (_currentPosition != null) {
        setState(() {
          _destination = LatLng(
            _currentPosition!.latitude + 0.01,
            _currentPosition!.longitude + 0.01,
          );
          _isDestinationSelected = true;
          _addMarker(_destination!, 'destination', 'Destination');
        });
        
        // Move camera to show both points
        _moveCameraToShowBoth();
      }
    }
  }

  Future<void> _moveCameraToShowBoth() async {
    if (_currentPosition == null || _destination == null) return;
    
    final GoogleMapController controller = await _controller.future;
    
    // Calculate bounds to fit both points
    final latLngBounds = LatLngBounds(
      southwest: LatLng(
        _currentPosition!.latitude < _destination!.latitude 
            ? _currentPosition!.latitude 
            : _destination!.latitude,
        _currentPosition!.longitude < _destination!.longitude 
            ? _currentPosition!.longitude 
            : _destination!.longitude,
      ),
      northeast: LatLng(
        _currentPosition!.latitude > _destination!.latitude 
            ? _currentPosition!.latitude 
            : _destination!.latitude,
        _currentPosition!.longitude > _destination!.longitude 
            ? _currentPosition!.longitude 
            : _destination!.longitude,
      ),
    );
    
    controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        latLngBounds,
        100.0, // padding
      ),
    );
  }

  @override
  void dispose() {
    _destinationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                // Google Map
                GoogleMap(
                  onMapCreated: _onMapCreated,
                  initialCameraPosition: CameraPosition(
                    target: _currentPosition ?? _initialPosition,
                    zoom: 15.0,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  markers: _markers,
                  polylines: _polylines,
                  onTap: (LatLng position) {
                    // Handle map tap if needed
                  },
                ),
                
                // Search Bar
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                      children: [
                        const Icon(Icons.search, color: Colors.grey),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _destinationController,
                            decoration: const InputDecoration(
                              hintText: 'Where to?',
                              border: InputBorder.none,
                              hintStyle: TextStyle(color: Colors.grey),
                            ),
                            onSubmitted: (_) => _onDestinationSelected(),
                          ),
                        ),
                        if (_destinationController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () {
                              setState(() {
                                _destinationController.clear();
                                _isDestinationSelected = false;
                                // Remove destination marker
                                _markers.removeWhere((marker) => marker.markerId.value == 'destination');
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                
                // Request Ride Button
                if (_isDestinationSelected)
                  Positioned(
                    bottom: MediaQuery.of(context).padding.bottom + 20,
                    left: 20,
                    right: 20,
                    child: ElevatedButton(
                      onPressed: () {
                        // Handle ride request
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Finding a driver...')),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: const Text(
                        'Request Ride',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
