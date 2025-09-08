import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

// Import services
import '../services/auth_service.dart';
import '../services/ride_service.dart';
import '../services/payment_service.dart';

// Provider for Firebase services
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

// Auth Provider
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

// Auth State Stream
final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

// Current User Provider
final currentUserProvider = StreamProvider<UserModel?>((ref) async* {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) {
    yield null;
    return;
  }
  
  // Get additional user data from Firestore
  final userDoc = await ref.read(firestoreProvider)
      .collection('users')
      .doc(user.uid)
      .get();
      
  if (userDoc.exists) {
    yield UserModel.fromFirestore(userDoc);
  } else {
    // Check if it's a driver
    final driverDoc = await ref.read(firestoreProvider)
        .collection('drivers')
        .doc(user.uid)
        .get();
        
    if (driverDoc.exists) {
      yield UserModel.fromFirestore(driverDoc, isDriver: true);
    } else {
      yield null;
    }
  }
});

// Ride Service Provider
final rideServiceProvider = Provider<RideService>((ref) {
  return RideService();
});

// Payment Service Provider
final paymentServiceProvider = Provider<PaymentService>((ref) {
  return PaymentService();
});

// Location Service Provider
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

// Current Location Provider
final currentLocationProvider = StreamProvider.autoDispose<Position>((ref) async* {
  final locationService = ref.watch(locationServiceProvider);
  
  // Request permission
  final hasPermission = await locationService.checkPermission();
  if (!hasPermission) {
    throw Exception('Location permission not granted');
  }
  
  // Get current position
  final position = await locationService.getCurrentPosition();
  yield position;
  
  // Listen to position updates
  await for (final update in locationService.getPositionStream()) {
    yield update;
  }
});

// Active Ride Provider
final activeRideProvider = StreamProvider.autoDispose<ActiveRide?>((ref) async* {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) {
    yield null;
    return;
  }
  
  final rideService = ref.watch(rideServiceProvider);
  final rideStream = rideService.getCurrentRide(user.id, user.isDriver);
  
  await for (final ride in rideStream) {
    if (ride.docs.isNotEmpty) {
      yield ActiveRide.fromFirestore(ride.docs.first);
    } else {
      yield null;
    }
  }
});

// User Model
class UserModel {
  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final String? photoUrl;
  final bool isDriver;
  final Map<String, dynamic>? driverInfo;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phoneNumber,
    this.photoUrl,
    this.isDriver = false,
    this.driverInfo,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc, {bool isDriver = false}) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      name: data['name'] ?? 'No Name',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      photoUrl: data['photoUrl'],
      isDriver: isDriver,
      driverInfo: isDriver ? data : null,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
}

// Active Ride Model
class ActiveRide {
  final String id;
  final String riderId;
  final String? driverId;
  final String status;
  final String pickupAddress;
  final String destinationAddress;
  final GeoPoint pickupLocation;
  final GeoPoint destinationLocation;
  final double estimatedFare;
  final double? finalFare;
  final double distance;
  final int estimatedDuration;
  final DateTime? startTime;
  final DateTime? endTime;
  final String paymentMethod;
  final DateTime createdAt;
  final DateTime updatedAt;

  ActiveRide({
    required this.id,
    required this.riderId,
    this.driverId,
    required this.status,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.pickupLocation,
    required this.destinationLocation,
    required this.estimatedFare,
    this.finalFare,
    required this.distance,
    required this.estimatedDuration,
    this.startTime,
    this.endTime,
    required this.paymentMethod,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ActiveRide.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ActiveRide(
      id: doc.id,
      riderId: data['riderId'],
      driverId: data['driverId'],
      status: data['status'] ?? 'requested',
      pickupAddress: data['pickupAddress'] ?? '',
      destinationAddress: data['destinationAddress'] ?? '',
      pickupLocation: data['pickupLocation'],
      destinationLocation: data['destinationLocation'],
      estimatedFare: (data['estimatedFare'] ?? 0.0).toDouble(),
      finalFare: data['finalFare']?.toDouble(),
      distance: (data['distance'] ?? 0.0).toDouble(),
      estimatedDuration: (data['estimatedDuration'] ?? 0).toInt(),
      startTime: data['startTime']?.toDate(),
      endTime: data['endTime']?.toDate(),
      paymentMethod: data['paymentMethod'] ?? 'cash',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
}

// Location Service
class LocationService {
  Future<bool> checkPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    // Check location permissions
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      return false;
    }
    
    return true;
  }

  Future<Position> getCurrentPosition() async {
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      ),
    );
  }
}
