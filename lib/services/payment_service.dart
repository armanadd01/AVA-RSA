import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_service.dart';

class PaymentService {
  final FirebaseFirestore _firestore = FirebaseService().firestore;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Add a payment method for a user
  Future<void> addPaymentMethod({
    required String userId,
    required String paymentMethodId,
    required String cardLast4,
    required String cardBrand,
    required int expiryMonth,
    required int expiryYear,
    bool isDefault = false,
  }) async {
    final paymentMethodData = {
      'paymentMethodId': paymentMethodId,
      'last4': cardLast4,
      'brand': cardBrand.toLowerCase(),
      'expiryMonth': expiryMonth,
      'expiryYear': expiryYear,
      'isDefault': isDefault,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('payment_methods')
        .doc(paymentMethodId)
        .set(paymentMethodData);

    // If this is set as default, update other payment methods
    if (isDefault) {
      await _setDefaultPaymentMethod(userId, paymentMethodId);
    }
  }

  // Set default payment method
  Future<void> _setDefaultPaymentMethod(String userId, String paymentMethodId) async {
    final batch = _firestore.batch();
    final paymentMethodsRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('payment_methods');

    // Get all payment methods
    final paymentMethods = await paymentMethodsRef.get();

    // Update all payment methods, setting isDefault to false
    for (var doc in paymentMethods.docs) {
      batch.update(doc.reference, {'isDefault': false});
    }

    // Set the selected method as default
    batch.update(paymentMethodsRef.doc(paymentMethodId), {'isDefault': true});

    await batch.commit();
  }

  // Get user's payment methods
  Stream<QuerySnapshot> getPaymentMethods(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('payment_methods')
        .orderBy('isDefault', descending: true)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Process ride payment
  Future<Map<String, dynamic>> processPayment({
    required String rideId,
    required String userId,
    required double amount,
    String? paymentMethodId,
    String paymentType = 'cash', // cash, card, mobile_money, etc.
  }) async {
    // In a real app, you would integrate with a payment gateway here
    // This is a simplified version that just records the transaction
    
    final paymentData = {
      'rideId': rideId,
      'userId': userId,
      'amount': amount,
      'currency': 'BDT',
      'status': 'completed', // pending, completed, failed, refunded
      'paymentMethod': paymentType,
      'paymentMethodId': paymentMethodId,
      'transactionId': 'txn_${DateTime.now().millisecondsSinceEpoch}',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final paymentRef = await _firestore.collection('payments').add(paymentData);

    // Update ride with payment information
    await _firestore.collection('rides').doc(rideId).update({
      'paymentId': paymentRef.id,
      'paymentStatus': 'completed',
      'finalFare': amount,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return {
      'success': true,
      'paymentId': paymentRef.id,
      'transactionId': paymentData['transactionId'],
    };
  }

  // Get payment history
  Stream<QuerySnapshot> getPaymentHistory(String userId, {int limit = 20}) {
    return _firestore
        .collection('payments')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots();
  }

  // Get driver earnings
  Stream<DocumentSnapshot> getDriverEarnings(String driverId) {
    return _firestore.collection('driver_earnings').doc(driverId).snapshots();
  }

  // Request payout
  Future<Map<String, dynamic>> requestPayout({
    required String driverId,
    required double amount,
    required String paymentMethod,
    required String accountDetails,
  }) async {
    // In a real app, you would integrate with a payout service here
    
    final payoutData = {
      'driverId': driverId,
      'amount': amount,
      'fee': _calculatePayoutFee(amount),
      'netAmount': amount - _calculatePayoutFee(amount),
      'currency': 'BDT',
      'status': 'pending', // pending, processing, completed, failed
      'paymentMethod': paymentMethod,
      'accountDetails': accountDetails,
      'requestedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final payoutRef = await _firestore.collection('payout_requests').add(payoutData);

    // Update driver's balance
    await _firestore.collection('driver_earnings').doc(driverId).update({
      'pendingPayout': FieldValue.increment(amount),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return {
      'success': true,
      'payoutId': payoutRef.id,
      'amount': amount,
      'fee': _calculatePayoutFee(amount),
      'netAmount': amount - _calculatePayoutFee(amount),
    };
  }

  // Calculate payout fee (simplified)
  double _calculatePayoutFee(double amount) {
    // Example: 2% fee with a minimum of 10 BDT
    return (amount * 0.02).clamp(10.0, 100.0);
  }

  // Get driver's wallet balance
  Future<Map<String, dynamic>> getWalletBalance(String driverId) async {
    final doc = await _firestore.collection('driver_earnings').doc(driverId).get();
    
    if (!doc.exists) {
      // Initialize wallet if it doesn't exist
      await _firestore.collection('driver_earnings').doc(driverId).set({
        'driverId': driverId,
        'balance': 0.0,
        'lifetimeEarnings': 0.0,
        'pendingPayout': 0.0,
        'lastPayout': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      return {
        'balance': 0.0,
        'lifetimeEarnings': 0.0,
        'pendingPayout': 0.0,
        'availableForPayout': 0.0,
      };
    }
    
    final data = doc.data()!;
    final balance = (data['balance'] ?? 0.0).toDouble();
    final pendingPayout = (data['pendingPayout'] ?? 0.0).toDouble();
    
    return {
      'balance': balance,
      'lifetimeEarnings': (data['lifetimeEarnings'] ?? 0.0).toDouble(),
      'pendingPayout': pendingPayout,
      'availableForPayout': (balance - pendingPayout).clamp(0.0, double.infinity),
      'currency': 'BDT',
    };
  }

  // Add funds to driver's wallet (for admin use or bonuses)
  Future<void> addToWallet({
    required String driverId,
    required double amount,
    required String type, // ride, bonus, adjustment, refund, etc.
    String? referenceId,
    String? description,
  }) async {
    final transactionData = {
      'driverId': driverId,
      'amount': amount,
      'type': type,
      'referenceId': referenceId,
      'description': description,
      'status': 'completed',
      'createdAt': FieldValue.serverTimestamp(),
    };

    final batch = _firestore.batch();
    final earningsRef = _firestore.collection('driver_earnings').doc(driverId);
    
    // Add transaction
    batch.set(
      _firestore.collection('wallet_transactions').doc(),
      transactionData,
    );
    
    // Update wallet balance
    batch.set(
      earningsRef,
      {
        'balance': FieldValue.increment(amount),
        if (type == 'ride') 'lifetimeEarnings': FieldValue.increment(amount),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }
}
