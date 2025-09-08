import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/error_utils.dart';

// Provider for bKash payment service
final bKashPaymentServiceProvider = Provider<BKashPaymentService>((ref) {
  return BKashPaymentService();
});

class BKashPaymentService {
  // Sandbox credentials - replace with your actual credentials in production
  static const String _sandboxUrl = 'https://tokenized.sandbox.bka.sh/v1.2.0-beta';
  static const String _username = 'sandboxTokenizedUser02';
  static const String _password = 'sandboxTokenizedUser02@12345';
  static const String _appKey = '4f6o0cjiki2rfm34kfdadf1f84';
  static const String _appSecret = '2is7hdkbqrvdfksgs3aaefuubs9fbs6da0jb94wjsfpe36f7hj0p8';
  
  String? _idToken;
  DateTime? _tokenExpiry;
  
  // Create a payment
  Future<Map<String, dynamic>> createPayment({
    required double amount,
    required String orderId,
    String? customerPhone,
  }) async {
    try {
      // Ensure we have a valid token
      await _ensureToken();
      
      final url = '$_sandboxUrl/tokenized/checkout/create';
      final headers = await _getAuthHeaders();
      
      // Generate a random merchant invoice number
      final merchantInvoiceNumber = 'INV-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(1000)}';
      
      final body = {
        'mode': '0000', // Test mode
        'payerReference': customerPhone ?? 'Customer',
        'callbackURL': 'ava-rides://payment-callback',
        'amount': amount.toStringAsFixed(2),
        'currency': 'BDT',
        'intent': 'sale',
        'merchantInvoiceNumber': merchantInvoiceNumber,
      };
      
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['statusCode'] == '0000') {
          return {
            'success': true,
            'paymentID': data['paymentID'],
            'bkashURL': data['bkashURL'],
            'callbackURL': data['callbackURL'],
            'paymentRequestID': data['paymentRequestID'],
            'merchantInvoiceNumber': merchantInvoiceNumber,
          };
        } else {
          throw Exception(data['statusMessage'] ?? 'Failed to create payment');
        }
      } else {
        throw Exception('Failed to create payment: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to create bKash payment');
      rethrow;
    }
  }
  
  // Execute a payment
  Future<Map<String, dynamic>> executePayment(String paymentId) async {
    try {
      await _ensureToken();
      
      final url = '$_sandboxUrl/tokenized/checkout/execute';
      final headers = await _getAuthHeaders();
      
      final body = {
        'paymentID': paymentId,
      };
      
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['statusCode'] == '0000') {
          return {
            'success': true,
            'transactionStatus': data['transactionStatus'],
            'paymentID': data['paymentID'],
            'merchantInvoiceNumber': data['merchantInvoiceNumber'],
            'amount': data['amount'],
            'currency': data['currency'],
            'transactionID': data['trxID'],
            'customerMsisdn': data['customerMsisdn'],
          };
        } else {
          throw Exception(data['statusMessage'] ?? 'Failed to execute payment');
        }
      } else {
        throw Exception('Failed to execute payment: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to execute bKash payment');
      rethrow;
    }
  }
  
  // Query a payment
  Future<Map<String, dynamic>> queryPayment(String paymentId) async {
    try {
      await _ensureToken();
      
      final url = '$_sandboxUrl/tokenized/checkout/query';
      final headers = await _getAuthHeaders();
      
      final body = {
        'paymentID': paymentId,
      };
      
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': data['statusCode'] == '0000',
          'statusCode': data['statusCode'],
          'statusMessage': data['statusMessage'],
          'transactionStatus': data['transactionStatus'],
          'paymentID': data['paymentID'],
          'merchantInvoiceNumber': data['merchantInvoiceNumber'],
          'amount': data['amount'],
          'currency': data['currency'],
          'transactionID': data['trxID'],
        };
      } else {
        throw Exception('Failed to query payment: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to query bKash payment');
      rethrow;
    }
  }
  
  // Refund a payment
  Future<Map<String, dynamic>> refundPayment({
    required String paymentId,
    required String transactionId,
    required double amount,
    String? reason = 'Refund',
  }) async {
    try {
      await _ensureToken();
      
      final url = '$_sandboxUrl/tokenized/checkout/payment/refund';
      final headers = await _getAuthHeaders();
      
      final body = {
        'paymentID': paymentId,
        'amount': amount.toStringAsFixed(2),
        'trxID': transactionId,
        'sku': 'refund',
        'reason': reason,
      };
      
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['statusCode'] == '0000') {
          return {
            'success': true,
            'refundTransactionID': data['refundTrxID'],
            'amount': data['amount'],
            'transactionStatus': data['transactionStatus'],
            'completedTime': data['completedTime'],
          };
        } else {
          throw Exception(data['statusMessage'] ?? 'Failed to process refund');
        }
      } else {
        throw Exception('Failed to process refund: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to process bKash refund');
      rethrow;
    }
  }
  
  // Get auth headers with token
  Future<Map<String, String>> _getAuthHeaders() async {
    await _ensureToken();
    
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': _idToken!,
      'X-APP-Key': _appKey,
    };
  }
  
  // Ensure we have a valid token
  Future<void> _ensureToken() async {
    if (_idToken == null || _isTokenExpired()) {
      await _getToken();
    }
  }
  
  // Check if token is expired
  bool _isTokenExpired() {
    return _tokenExpiry == null || _tokenExpiry!.isBefore(DateTime.now().add(const Duration(minutes: 5)));
  }
  
  // Get bKash token
  Future<void> _getToken() async {
    try {
      final url = '$_sandboxUrl/tokenized/checkout/token/grant';
      
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'username': _username,
          'password': _password,
        },
        body: jsonEncode({
          'app_key': _appKey,
          'app_secret': _appSecret,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          _idToken = data['id_token'];
          _tokenExpiry = DateTime.now().add(Duration(seconds: int.parse(data['expires_in'] ?? '3600')));
        } else {
          throw Exception('Failed to get token: ${data['msg']}');
        }
      } else {
        throw Exception('Failed to get token: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      developer.log('Failed to get bKash token', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }
  
  // Get payment history for a user
  Future<List<Map<String, dynamic>>> getPaymentHistory(String userId) async {
    // In a real app, this would fetch from your backend
    return [];
  }
  
  // Save payment record to Firestore
  Future<void> savePaymentRecord({
    required String userId,
    required String paymentId,
    required String transactionId,
    required double amount,
    required String status,
    required String paymentMethod,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');
      
      // In a real app, you would save this to your backend
      // This is just a placeholder
      developer.log('Saving payment record', 
        name: 'bKashPayment',
        error: {
          'userId': userId,
          'paymentId': paymentId,
          'transactionId': transactionId,
          'amount': amount,
          'status': status,
          'paymentMethod': paymentMethod,
          'metadata': metadata,
        },
      );
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Failed to save payment record');
      rethrow;
    }
  }
}
