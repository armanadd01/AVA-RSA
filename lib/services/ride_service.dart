import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geoflutterfire2/geoflutterfire2.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_service.dart';

class RideService {
  final FirebaseFirestore _firestore = FirebaseService().firestore;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final geo = GeoFlutterFire();

  // Create a new ride request
  Future<DocumentReference> createRideRequest({
    required String riderId,
    required String pickupAddress,
    required String destinationAddress,
    required double pickupLat,
    required double pickupLng,
    required double destLat,
    required double destLng,
    required double estimatedFare,
    required double distance,
    required int estimatedDuration,
    required String paymentMethod,
  }) async {
    final rideData = {
      'riderId': riderId,
      'driverId': null,
      'status': 'requested', // requested, accepted, arrived, in_progress, completed, cancelled
      'pickupAddress': pickupAddress,
      'destinationAddress': destinationAddress,
      'pickupLocation': GeoPoint(pickupLat, pickupLng),
      'destinationLocation': GeoPoint(destLat, destLng),
      'estimatedFare': estimatedFare,
      'finalFare': null,
      'distance': distance, // in kilometers
      'estimatedDuration': estimatedDuration, // in seconds
      'startTime': FieldValue.serverTimestamp(),
      'endTime': null,
      'paymentMethod': paymentMethod,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Add ride request to the rides collection
    return await _firestore.collection('rides').add(rideData);
  }

  // Stream active ride requests for drivers
  Stream<QuerySnapshot> streamActiveRideRequests(GeoPoint driverLocation, double radiusInKm) {
    final geo = GeoFlutterFire();
    final center = geo.point(
      latitude: driverLocation.latitude,
      longitude: driverLocation.longitude,
    );
    
    return _firestore
        .collection('rides')
        .where('status', isEqualTo: 'requested')
        .where('createdAt', isGreaterThan: DateTime.now().subtract(const Duration(minutes: 15)))
        .snapshots();
  }

  // Accept a ride request
  Future<void> acceptRideRequest(String rideId, String driverId) async {
    await _firestore.collection('rides').doc(rideId).update({
      'driverId': driverId,
      'status': 'accepted',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update ride status
  Future<void> updateRideStatus(String rideId, String status) async {
    await _firestore.collection('rides').doc(rideId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
      ...(status == 'completed' || status == 'cancelled' 
          ? {'endTime': FieldValue.serverTimestamp()}
          : {}),
    });
  }

  // Update driver's location
  Future<void> updateDriverLocation({
    required String driverId,
    required double latitude,
    required double longitude,
    double? heading,
    bool isActive = true,
  }) async {
    final location = GeoPoint(latitude, longitude);
    
    await _firestore.collection('drivers').doc(driverId).update({
      'location': location,
      'lastUpdated': FieldValue.serverTimestamp(),
      'isOnline': isActive,
      'heading': heading,
    });
  }

  // Stream driver's location
  Stream<DocumentSnapshot> streamDriverLocation(String driverId) {
    return _firestore.collection('drivers').doc(driverId).snapshots();
  }

  // Get current ride for user
  Stream<QuerySnapshot> getCurrentRide(String userId, bool isDriver) {
    final field = isDriver ? 'driverId' : 'riderId';
    
    return _firestore
        .collection('rides')
        .where(field, isEqualTo: userId)
        .where('status', whereIn: ['requested', 'accepted', 'arrived', 'in_progress'])
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots();
  }

  // Complete a ride
  Future<void> completeRide({
    required String rideId,
    required double finalFare,
    String? paymentId,
  }) async {
    final updates = {
      'status': 'completed',
      'finalFare': finalFare,
      'endTime': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (paymentId != null) {
      updates['paymentId'] = paymentId;
    }

    await _firestore.collection('rides').doc(rideId).update(updates);
  }

  // Rate a ride
  Future<void> rateRide({
    required String rideId,
    required double rating,
    required String ratedBy, // 'rider' or 'driver'
    String? feedback,
  }) async {
    final field = '${ratedBy}Rating';
    final updateData = {
      field: rating,
      '${ratedBy}Feedback': feedback,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('rides').doc(rideId).update(updateData);
  }

  // Get ride history
  Stream<QuerySnapshot> getRideHistory(String userId, {bool isDriver = false, int limit = 20}) {
    final field = isDriver ? 'driverId' : 'riderId';
    
    return _firestore
        .collection('rides')
        .where(field, isEqualTo: userId)
        .where('status', whereIn: ['completed', 'cancelled'])
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots();
  }

  // Cancel a ride
  Future<void> cancelRide(String rideId, {String? reason, String? cancelledBy}) async {
    final updateData = {
      'status': 'cancelled',
      'cancelledAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (reason != null) {
      updateData['cancellationReason'] = reason;
    }

    if (cancelledBy != null) {
      updateData['cancelledBy'] = cancelledBy; // 'rider' or 'driver'
    }

    await _firestore.collection('rides').doc(rideId).update(updateData);
  }

  // Get nearby available drivers
  Stream<QuerySnapshot> getNearbyDrivers(GeoPoint location, double radiusInKm) {
    final geo = GeoFlutterFire();
    final center = geo.point(
      latitude: location.latitude,
      longitude: location.longitude,
    );
    
    // In a real app, you would use geohash queries for better performance
    return _firestore
        .collection('drivers')
        .where('isOnline', isEqualTo: true)
        .where('isAvailable', isEqualTo: true)
        .snapshots();
  }

  // Update driver's availability
  Future<void> updateDriverAvailability(String driverId, bool isAvailable) async {
    await _firestore.collection('drivers').doc(driverId).update({
      'isAvailable': isAvailable,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Send ride notification
  Future<void> sendRideNotification({
    required String userId,
    required String title,
    required String body,
    required Map<String, dynamic> data,
    bool isDriver = false,
  }) async {
    try {
      // In a real app, you would use Firebase Cloud Messaging to send notifications
      // This is a simplified version that stores the notification in the database
      final collection = isDriver ? 'driver_notifications' : 'user_notifications';
      
      await _firestore.collection(collection).add({
        'userId': userId,
        'title': title,
        'body': body,
        'data': data,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending notification: $e');
    }
  }
}
