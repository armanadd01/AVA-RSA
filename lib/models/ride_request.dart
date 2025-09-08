import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class RideRequest {
  final String id;
  final String riderId;
  final String? driverId;
  final String status; // 'pending', 'accepted', 'arrived', 'in_progress', 'completed', 'cancelled'
  final String pickupAddress;
  final String destinationAddress;
  final LatLng pickupLocation;
  final LatLng destinationLocation;
  final double estimatedFare;
  final double? finalFare;
  final double distance; // in kilometers
  final int estimatedDuration; // in seconds
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? startTime;
  final DateTime? endTime;
  final String paymentMethod;
  final String? paymentStatus;
  final String? riderName;
  final String? riderPhone;
  final String? driverName;
  final String? driverPhone;
  final String? vehicleType;
  final String? vehicleNumber;
  final Map<String, dynamic>? additionalInfo;

  RideRequest({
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
    required this.createdAt,
    required this.updatedAt,
    this.startTime,
    this.endTime,
    required this.paymentMethod,
    this.paymentStatus,
    this.riderName,
    this.riderPhone,
    this.driverName,
    this.driverPhone,
    this.vehicleType,
    this.vehicleNumber,
    this.additionalInfo,
  });

  // Create a RideRequest from a Firestore document
  factory RideRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Handle GeoPoint to LatLng conversion
    LatLng _parseGeoPoint(dynamic point) {
      if (point is GeoPoint) {
        return LatLng(point.latitude, point.longitude);
      } else if (point is Map && point['latitude'] != null && point['longitude'] != null) {
        return LatLng(
          (point['latitude'] as num).toDouble(),
          (point['longitude'] as num).toDouble(),
        );
      }
      return const LatLng(0, 0); // Default value if parsing fails
    }
    
    return RideRequest(
      id: doc.id,
      riderId: data['riderId'] ?? '',
      driverId: data['driverId'],
      status: data['status'] ?? 'pending',
      pickupAddress: data['pickupAddress'] ?? '',
      destinationAddress: data['destinationAddress'] ?? '',
      pickupLocation: _parseGeoPoint(data['pickupLocation']),
      destinationLocation: _parseGeoPoint(data['destinationLocation']),
      estimatedFare: (data['estimatedFare'] ?? 0.0).toDouble(),
      finalFare: data['finalFare']?.toDouble(),
      distance: (data['distance'] ?? 0.0).toDouble(),
      estimatedDuration: (data['estimatedDuration'] ?? 0).toInt(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      startTime: data['startTime']?.toDate(),
      endTime: data['endTime']?.toDate(),
      paymentMethod: data['paymentMethod'] ?? 'cash',
      paymentStatus: data['paymentStatus'],
      riderName: data['riderName'],
      riderPhone: data['riderPhone'],
      driverName: data['driverName'],
      driverPhone: data['driverPhone'],
      vehicleType: data['vehicleType'],
      vehicleNumber: data['vehicleNumber'],
      additionalInfo: data['additionalInfo'] is Map<String, dynamic> 
          ? Map<String, dynamic>.from(data['additionalInfo']) 
          : null,
    );
  }

  // Convert RideRequest to a Map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'riderId': riderId,
      if (driverId != null) 'driverId': driverId,
      'status': status,
      'pickupAddress': pickupAddress,
      'destinationAddress': destinationAddress,
      'pickupLocation': GeoPoint(pickupLocation.latitude, pickupLocation.longitude),
      'destinationLocation': GeoPoint(destinationLocation.latitude, destinationLocation.longitude),
      'estimatedFare': estimatedFare,
      if (finalFare != null) 'finalFare': finalFare,
      'distance': distance,
      'estimatedDuration': estimatedDuration,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      if (startTime != null) 'startTime': Timestamp.fromDate(startTime!),
      if (endTime != null) 'endTime': Timestamp.fromDate(endTime!),
      'paymentMethod': paymentMethod,
      if (paymentStatus != null) 'paymentStatus': paymentStatus,
      if (riderName != null) 'riderName': riderName,
      if (riderPhone != null) 'riderPhone': riderPhone,
      if (driverName != null) 'driverName': driverName,
      if (driverPhone != null) 'driverPhone': driverPhone,
      if (vehicleType != null) 'vehicleType': vehicleType,
      if (vehicleNumber != null) 'vehicleNumber': vehicleNumber,
      if (additionalInfo != null) 'additionalInfo': additionalInfo,
    };
  }

  // Create a copy of the RideRequest with updated fields
  RideRequest copyWith({
    String? id,
    String? riderId,
    String? driverId,
    String? status,
    String? pickupAddress,
    String? destinationAddress,
    LatLng? pickupLocation,
    LatLng? destinationLocation,
    double? estimatedFare,
    double? finalFare,
    double? distance,
    int? estimatedDuration,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? startTime,
    DateTime? endTime,
    String? paymentMethod,
    String? paymentStatus,
    String? riderName,
    String? riderPhone,
    String? driverName,
    String? driverPhone,
    String? vehicleType,
    String? vehicleNumber,
    Map<String, dynamic>? additionalInfo,
  }) {
    return RideRequest(
      id: id ?? this.id,
      riderId: riderId ?? this.riderId,
      driverId: driverId ?? this.driverId,
      status: status ?? this.status,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      destinationAddress: destinationAddress ?? this.destinationAddress,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      destinationLocation: destinationLocation ?? this.destinationLocation,
      estimatedFare: estimatedFare ?? this.estimatedFare,
      finalFare: finalFare ?? this.finalFare,
      distance: distance ?? this.distance,
      estimatedDuration: estimatedDuration ?? this.estimatedDuration,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      riderName: riderName ?? this.riderName,
      riderPhone: riderPhone ?? this.riderPhone,
      driverName: driverName ?? this.driverName,
      driverPhone: driverPhone ?? this.driverPhone,
      vehicleType: vehicleType ?? this.vehicleType,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      additionalInfo: additionalInfo ?? this.additionalInfo,
    );
  }

  // Check if the ride is active
  bool get isActive => 
      status == 'accepted' || 
      status == 'arrived' || 
      status == 'in_progress';

  // Get the current status as a display string
  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Waiting for driver';
      case 'accepted':
        return 'Driver on the way';
      case 'arrived':
        return 'Driver has arrived';
      case 'in_progress':
        return 'Trip in progress';
      case 'completed':
        return 'Trip completed';
      case 'cancelled':
        return 'Trip cancelled';
      default:
        return status;
    }
  }
}
