import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';

import '../../../services/bKash_payment_service.dart';
import '../../../utils/error_utils.dart';

class PaymentConfirmationScreen extends ConsumerStatefulWidget {
  final double amount;
  final String orderId;
  final String? customerPhone;
  final Function(bool success, Map<String, dynamic>? response) onPaymentComplete;

  const PaymentConfirmationScreen({
    Key? key,
    required this.amount,
    required this.orderId,
    this.customerPhone,
    required this.onPaymentComplete,
  }) : super(key: key);

  @override
  ConsumerState<PaymentConfirmationScreen> createState() => _PaymentConfirmationScreenState();
}

class _PaymentConfirmationScreenState extends ConsumerState<PaymentConfirmationScreen> {
  bool _isProcessing = true;
  bool _isSuccess = false;
  String _statusMessage = 'Processing your payment...';
  Map<String, dynamic>? _paymentResponse;

  @override
  void initState() {
    super.initState();
    _processPayment();
  }

  Future<void> _processPayment() async {
    try {
      final paymentService = ref.read(bKashPaymentServiceProvider);
      
      // Step 1: Create payment
      final createPaymentResponse = await paymentService.createPayment(
        amount: widget.amount,
        orderId: widget.orderId,
        customerPhone: widget.customerPhone,
      );

      if (!mounted) return;
      
      if (createPaymentResponse['success'] == true) {
        setState(() {
          _statusMessage = 'Redirecting to payment...';
        });
        
        // In a real app, you would navigate to the bKash payment URL
        // For this example, we'll simulate a successful payment
        await Future.delayed(const Duration(seconds: 2));
        
        // Simulate a successful payment response
        final paymentResponse = {
          'success': true,
          'transactionID': 'TXN${DateTime.now().millisecondsSinceEpoch}',
          'amount': widget.amount.toStringAsFixed(2),
          'currency': 'BDT',
          'status': 'Completed',
          'timestamp': DateTime.now().toIso8601String(),
        };
        
        // Save payment record
        await paymentService.savePaymentRecord(
          userId: 'current_user_id', // Replace with actual user ID
          paymentId: createPaymentResponse['paymentID'],
          transactionId: paymentResponse['transactionID'],
          amount: widget.amount,
          status: 'completed',
          paymentMethod: 'bKash',
          metadata: {
            'orderId': widget.orderId,
            'customerPhone': widget.customerPhone,
          },
        );
        
        if (mounted) {
          setState(() {
            _isProcessing = false;
            _isSuccess = true;
            _statusMessage = 'Payment successful!';
            _paymentResponse = paymentResponse;
          });
          
          // Notify parent widget
          widget.onPaymentComplete(true, paymentResponse);
        }
      } else {
        throw Exception('Failed to create payment');
      }
    } catch (e, stackTrace) {
      await ErrorUtils.logError(e, stackTrace, message: 'Payment failed');
      
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isSuccess = false;
          _statusMessage = 'Payment failed. Please try again.';
        });
        
        // Notify parent widget
        widget.onPaymentComplete(false, {'error': e.toString()});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Confirmation'),
        automaticallyImplyLeading: !_isProcessing,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isProcessing)
                Lottie.asset(
                  'assets/animations/processing.json',
                  width: 200,
                  height: 200,
                  fit: BoxFit.contain,
                )
              else if (_isSuccess)
                Lottie.asset(
                  'assets/animations/success.json',
                  width: 200,
                  height: 200,
                  fit: BoxFit.contain,
                )
              else
                Lottie.asset(
                  'assets/animations/error.json',
                  width: 200,
                  height: 200,
                  fit: BoxFit.contain,
                ),
              
              const SizedBox(height: 32),
              
              Text(
                _statusMessage,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: _isProcessing 
                      ? theme.colorScheme.primary
                      : _isSuccess 
                          ? theme.colorScheme.primary
                          : theme.colorScheme.error,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              
              if (!_isProcessing && _paymentResponse != null) ...[
                const SizedBox(height: 24),
                _buildPaymentDetails(theme),
              ],
              
              const Spacer(),
              
              if (!_isProcessing)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Done'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildPaymentDetails(ThemeData theme) {
    if (_paymentResponse == null) return const SizedBox.shrink();
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailRow('Amount', '৳${_paymentResponse!['amount']}'),
          const Divider(height: 24),
          _buildDetailRow('Transaction ID', _paymentResponse!['transactionID'] ?? 'N/A'),
          const SizedBox(height: 8),
          _buildDetailRow('Status', _paymentResponse!['status'] ?? 'N/A'),
          if (_paymentResponse!['timestamp'] != null) ...[
            const SizedBox(height: 8),
            _buildDetailRow(
              'Date', 
              '${DateTime.parse(_paymentResponse!['timestamp']).toLocal()}'.split('.')[0],
            ),
          ],
        ],
      ),
    );
  }
  
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
