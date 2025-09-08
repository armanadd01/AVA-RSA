import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/ride_request.dart';
import '../services/ride_service.dart';

// Provider for driver dashboard state
final driverDashboardProvider = StateNotifierProvider<DriverDashboardNotifier, DriverDashboardState>(
  (ref) => DriverDashboardNotifier(
    rideService: ref.watch(rideServiceProvider),
    firestore: FirebaseFirestore.instance,
  )..initialize(),
);

class DriverDashboardNotifier extends StateNotifier<DriverDashboardState> {
  final RideService _rideService;
  final FirebaseFirestore _firestore;
  
  StreamSubscription? _rideRequestSubscription;
  StreamSubscription? _locationSubscription;
  
  DriverDashboardNotifier({
    required RideService rideService,
    required FirebaseFirestore firestore,
  })  : _rideService = rideService,
        _firestore = firestore,
        super(const DriverDashboardState());

  // Initialize the dashboard
  Future<void> initialize() async {
    // Set up location updates
    _setupLocationUpdates();
    
    // Set up ride request listener
    _setupRideRequestListener();
    
    // Load driver data
    await _loadDriverData();
  }
  
  // Load driver data from Firestore
  Future<void> _loadDriverData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      
      final driverDoc = await _firestore.collection('drivers').doc(user.uid).get();
      if (driverDoc.exists) {
        state = state.copyWith(
          isOnline: driverDoc.data()?['isOnline'] ?? false,
          isAvailable: driverDoc.data()?['isAvailable'] ?? false,
        );
      }
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to load driver data: ${e.toString()}',
      );
    }
  }
  
  // Set up location updates
  void _setupLocationUpdates() async {
    final hasPermission = await _handleLocationPermission();
    if (!hasPermission) {
      state = state.copyWith(
        error: 'Location permission not granted',
      );
      return;
    }
    
    _locationSubscription = Geolocator.getPositionStream().listen((position) {
      _updateDriverLocation(position);
    });
  }
  
  // Handle location permission
  Future<bool> _handleLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;
    
    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      state = state.copyWith(
        error: 'Location services are disabled',
      );
      return false;
    }
    
    // Check location permissions
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        state = state.copyWith(
          error: 'Location permissions are denied',
        );
        return false;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      state = state.copyWith(
        error: 'Location permissions are permanently denied',
      );
      return false;
    }
    
    return true;
  }
  
  // Update driver's location in Firestore
  void _updateDriverLocation(Position position) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !state.isOnline) return;
    
    try {
      await _rideService.updateDriverLocation(
        driverId: user.uid,
        latitude: position.latitude,
        longitude: position.longitude,
        heading: position.heading,
        isActive: state.isOnline,
      );
      
      state = state.copyWith(
        currentLocation: position,
      );
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to update location: ${e.toString()}',
      );
    }
  }
  
  // Set up ride request listener
  void _setupRideRequestListener() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    _rideRequestSubscription = _firestore
        .collection('ride_requests')
        .where('status', isEqualTo: 'pending')
        .where('driverId', isNull: true)
        .where('createdAt', isGreaterThan: Timestamp.fromDate(
          DateTime.now().subtract(const Duration(minutes: 15)),
        ))
        .snapshots()
        .listen((snapshot) {
          if (snapshot.docs.isNotEmpty && state.isOnline && state.isAvailable) {
            final request = RideRequest.fromFirestore(snapshot.docs.first);
            state = state.copyWith(
              activeRideRequest: request,
              showRideRequest: true,
            );
          }
        });
  }
  
  // Toggle online/offline status
  Future<void> toggleOnlineStatus(bool isOnline) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    try {
      await _firestore.collection('drivers').doc(user.uid).update({
        'isOnline': isOnline,
        'isAvailable': isOnline, // Reset availability when going online
        'lastOnline': FieldValue.serverTimestamp(),
      });
      
      state = state.copyWith(
        isOnline: isOnline,
        isAvailable: isOnline, // Reset availability when going online
      );
      
      // If going online, start location updates
      if (isOnline) {
        _setupLocationUpdates();
      } else {
        // If going offline, cancel any active ride request
        if (state.activeRideRequest != null) {
          await _declineRideRequest();
        }
      }
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to update online status: ${e.toString()}',
      );
    }
  }
  
  // Toggle availability status
  Future<void> toggleAvailability(bool isAvailable) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    try {
      await _firestore.collection('drivers').doc(user.uid).update({
        'isAvailable': isAvailable,
      });
      
      state = state.copyWith(isAvailable: isAvailable);
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to update availability: ${e.toString()}',
      );
    }
  }
  
  // Accept a ride request
  Future<void> acceptRideRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    final request = state.activeRideRequest;
    
    if (user == null || request == null) return;
    
    try {
      // Update the ride request
      await _rideService.acceptRideRequest(request.id, user.uid);
      
      // Update local state
      state = state.copyWith(
        showRideRequest: false,
        activeRideRequest: request.copyWith(
          status: 'accepted',
          driverId: user.uid,
        ),
      );
      
      // Mark driver as not available
      await toggleAvailability(false);
      
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to accept ride request: ${e.toString()}',
      );
    }
  }
  
  // Decline a ride request
  Future<void> _declineRideRequest() async {
    final request = state.activeRideRequest;
    if (request == null) return;
    
    try {
      // In a real app, you might want to update the ride request status
      // to indicate it was declined by this driver
      
      // Clear the active request
      state = state.copyWith(
        activeRideRequest: null,
        showRideRequest: false,
      );
      
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to decline ride request: ${e.toString()}',
      );
    }
  }
  
  // Dismiss the ride request
  void dismissRideRequest() {
    state = state.copyWith(showRideRequest: false);
  }
  
  // Clear any error
  void clearError() {
    state = state.copyWith(error: null);
  }
  
  @override
  void dispose() {
    _rideRequestSubscription?.cancel();
    _locationSubscription?.cancel();
    super.dispose();
  }
}

// State class for driver dashboard
class DriverDashboardState {
  final bool isOnline;
  final bool isAvailable;
  final RideRequest? activeRideRequest;
  final bool showRideRequest;
  final Position? currentLocation;
  final String? error;
  
  const DriverDashboardState({
    this.isOnline = false,
    this.isAvailable = false,
    this.activeRideRequest,
    this.showRideRequest = false,
    this.currentLocation,
    this.error,
  });
  
  DriverDashboardState copyWith({
    bool? isOnline,
    bool? isAvailable,
    RideRequest? activeRideRequest,
    bool? showRideRequest,
    Position? currentLocation,
    String? error,
  }) {
    return DriverDashboardState(
      isOnline: isOnline ?? this.isOnline,
      isAvailable: isAvailable ?? this.isAvailable,
      activeRideRequest: activeRideRequest ?? this.activeRideRequest,
      showRideRequest: showRideRequest ?? this.showRideRequest,
      currentLocation: currentLocation ?? this.currentLocation,
      error: error,
    );
  }
}
