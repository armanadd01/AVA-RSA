import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/payment_method.dart';
import 'bKash_payment_screen.dart';
import 'payment_confirmation_screen.dart';

class PaymentMethodScreen extends ConsumerStatefulWidget {
  final double amount;
  final String orderId;
  final String? customerPhone;
  final Function(bool success, Map<String, dynamic>? response) onPaymentComplete;

  const PaymentMethodScreen({
    Key? key,
    required this.amount,
    required this.orderId,
    this.customerPhone,
    required this.onPaymentComplete,
  }) : super(key: key);

  @override
  ConsumerState<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends ConsumerState<PaymentMethodScreen> {
  PaymentMethod? _selectedMethod;
  bool _isProcessing = false;

  // Available payment methods
  final List<PaymentMethod> _paymentMethods = [
    PaymentMethod(
      id: 'bkash',
      name: 'bKash',
      description: 'Pay with bKash account',
      icon: Icons.account_balance_wallet,
      color: const Color(0xFFE2136E),
    ),
    PaymentMethod(
      id: 'nagad',
      name: 'Nagad',
      description: 'Pay with Nagad account',
      icon: Icons.mobile_friendly,
      color: const Color(0xFFE31B54),
      isComingSoon: true,
    ),
    PaymentMethod(
      id: 'card',
      name: 'Credit/Debit Card',
      description: 'Pay with Visa/Mastercard',
      icon: Icons.credit_card,
      color: const Color(0xFF1A73E8),
      isComingSoon: true,
    ),
    PaymentMethod(
      id: 'cash',
      name: 'Cash on Delivery',
      description: 'Pay in cash when you receive the service',
      icon: Icons.money,
      color: Colors.green,
    ),
  ];

  Future<void> _processPayment() async {
    if (_selectedMethod == null) return;
    
    setState(() {
      _isProcessing = true;
    });

    try {
      if (_selectedMethod!.id == 'bkash') {
        // Navigate to bKash payment screen
        if (!mounted) return;
        
        final result = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => BKashPaymentScreen(
              amount: widget.amount,
              orderId: widget.orderId,
              customerPhone: widget.customerPhone,
              onPaymentComplete: widget.onPaymentComplete,
            ),
          ),
        );
        
        if (result == true && mounted) {
          Navigator.of(context).pop(true);
        }
      } else if (_selectedMethod!.id == 'cash') {
        // Handle cash payment
        if (mounted) {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => PaymentConfirmationScreen(
                amount: widget.amount,
                orderId: widget.orderId,
                customerPhone: widget.customerPhone,
                onPaymentComplete: (success, response) {
                  widget.onPaymentComplete(success, response);
                  if (success && mounted) {
                    Navigator.of(context).pop(true);
                  }
                },
              ),
            ),
          );
          
          if (result == true && mounted) {
            Navigator.of(context).pop(true);
          }
        }
      } else {
        // Show coming soon message for other payment methods
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('This payment method is coming soon!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Payment Method'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Order summary
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceVariant,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Summary',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSummaryRow('Order ID', '#${widget.orderId}'),
                const SizedBox(height: 8),
                _buildSummaryRow('Amount', '৳${widget.amount.toStringAsFixed(2)}'),
                const SizedBox(height: 8),
                _buildSummaryRow('Payment Status', 'Pending', isBold: true),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Payment methods list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _paymentMethods.length,
              itemBuilder: (context, index) {
                final method = _paymentMethods[index];
                return _buildPaymentMethodTile(method);
              },
            ),
          ),
          
          // Pay now button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedMethod == null || _isProcessing
                    ? null
                    : _processPayment,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  backgroundColor: _selectedMethod?.color ?? theme.primaryColor,
                  disabledBackgroundColor: Colors.grey[300],
                ),
                child: _isProcessing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        _selectedMethod?.id == 'cash'
                            ? 'Confirm Order'
                            : 'Pay ৳${widget.amount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
  
  Widget _buildPaymentMethodTile(PaymentMethod method) {
    final isSelected = _selectedMethod?.id == method.id;
    final theme = Theme.of(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(color: theme.primaryColor, width: 2)
            : BorderSide(color: Colors.grey[300]!),
      ),
      elevation: 0,
      child: ListTile(
        onTap: method.isComingSoon
            ? null
            : () {
                setState(() {
                  _selectedMethod = method;
                });
              },
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: method.color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(method.icon, color: method.color),
        ),
        title: Text(
          method.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: method.isComingSoon ? Colors.grey : null,
          ),
        ),
        subtitle: Text(
          method.isComingSoon ? 'Coming Soon' : method.description,
          style: TextStyle(
            color: method.isComingSoon ? Colors.orange : null,
          ),
        ),
        trailing: isSelected
            ? Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 16),
              )
            : null,
      ),
    );
  }
}
