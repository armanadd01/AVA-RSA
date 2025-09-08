import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_service.dart';

enum UserType { rider, driver, unknown }

class AuthService {
  final FirebaseAuth _auth = FirebaseService().auth;
  final FirebaseFirestore _firestore = FirebaseService().firestore;
  final FirebaseMessaging _messaging = FirebaseService().messaging;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with phone number
  Future<void> signInWithPhoneNumber(
    String phoneNumber, {
    required Function(PhoneAuthCredential) verificationCompleted,
    required Function(FirebaseAuthException) verificationFailed,
    required Function(String, int?) codeSent,
    required Function(String) codeAutoRetrievalTimeout,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: verificationCompleted,
      verificationFailed: verificationFailed,
      codeSent: codeSent,
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
      timeout: const Duration(seconds: 60),
    );
  }

  // Verify OTP code
  Future<UserCredential> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    
    return await _auth.signInWithCredential(credential);
  }

  // Create user profile
  Future<void> createUserProfile({
    required String uid,
    required String phoneNumber,
    required String name,
    required String email,
    required UserType userType,
  }) async {
    final userData = {
      'uid': uid,
      'phoneNumber': phoneNumber,
      'name': name,
      'email': email,
      'userType': userType.toString().split('.').last,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'fcmToken': await _getFcmToken(),
    };

    final collection = userType == UserType.driver ? 'drivers' : 'users';
    
    await _firestore.collection(collection).doc(uid).set(userData, SetOptions(merge: true));
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String uid,
    required Map<String, dynamic> updates,
    UserType? userType,
  }) async {
    updates['updatedAt'] = FieldValue.serverTimestamp();
    
    final collection = userType?.toString().split('.').last ?? 'users';
    await _firestore.collection(collection).doc(uid).update(updates);
  }

  // Get current user type
  Future<UserType> getUserType(String uid) async {
    try {
      // Check if user exists in drivers collection
      final driverDoc = await _firestore.collection('drivers').doc(uid).get();
      if (driverDoc.exists) {
        return UserType.driver;
      }
      
      // Check if user exists in users collection
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        return UserType.rider;
      }
      
      return UserType.unknown;
    } catch (e) {
      return UserType.unknown;
    }
  }

  // Update FCM token
  Future<void> updateFcmToken(String uid, UserType userType) async {
    final token = await _getFcmToken();
    if (token == null) return;
    
    final collection = userType == UserType.driver ? 'drivers' : 'users';
    await _firestore.collection(collection).doc(uid).update({
      'fcmToken': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Sign out
  Future<void> signOut() async {
    // Remove FCM token before signing out
    final user = _auth.currentUser;
    if (user != null) {
      final userType = await getUserType(user.uid);
      if (userType != UserType.unknown) {
        final collection = userType == UserType.driver ? 'drivers' : 'users';
        await _firestore.collection(collection).doc(user.uid).update({
          'fcmToken': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    
    await _auth.signOut();
  }

  // Get FCM token
  Future<String?> _getFcmToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      return null;
    }
  }

  // Get user data
  Future<Map<String, dynamic>?> getUserData(String uid, UserType userType) async {
    final collection = userType == UserType.driver ? 'drivers' : 'users';
    final doc = await _firestore.collection(collection).doc(uid).get();
    return doc.data();
  }

  // Stream user data
  Stream<DocumentSnapshot<Map<String, dynamic>>> streamUserData(String uid, UserType userType) {
    final collection = userType == UserType.driver ? 'drivers' : 'users';
    return _firestore.collection(collection).doc(uid).snapshots();
  }

  // Check if phone number exists
  Future<bool> phoneNumberExists(String phoneNumber, {UserType? userType}) async {
    final formattedPhone = _formatPhoneNumber(phoneNumber);
    
    if (userType == null || userType == UserType.rider) {
      final userQuery = await _firestore
          .collection('users')
          .where('phoneNumber', isEqualTo: formattedPhone)
          .limit(1)
          .get();
      
      if (userQuery.docs.isNotEmpty) return true;
    }
    
    if (userType == null || userType == UserType.driver) {
      final driverQuery = await _firestore
          .collection('drivers')
          .where('phoneNumber', isEqualTo: formattedPhone)
          .limit(1)
          .get();
      
      if (driverQuery.docs.isNotEmpty) return true;
    }
    
    return false;
  }

  // Format phone number to standard format
  String _formatPhoneNumber(String phoneNumber) {
    // Remove all non-numeric characters
    String digits = phoneNumber.replaceAll(RegExp(r'\D+'), ''); 
    
    // Handle international numbers (assuming BD numbers for now)
    if (digits.startsWith('0')) {
      return '+880${digits.substring(1)}';
    } else if (digits.startsWith('880')) {
      return '+$digits';
    } else if (!digits.startsWith('+')) {
      return '+88$digits';
    }
    
    return digits;
  }
}
