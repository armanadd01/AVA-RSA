import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'rider_verification_screen.dart';
import 'rider_home_screen.dart';

class RiderLoginScreen extends StatefulWidget {
  const RiderLoginScreen({super.key});

  @override
  State<RiderLoginScreen> createState() => _RiderLoginScreenState();
}

class _RiderLoginScreenState extends State<RiderLoginScreen> {
  final _phoneNumberController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo and Welcome Text
              Column(
                children: [
                  Text(
                    'AVA',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.primaryColor,
                      fontSize: 48.0,
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  Text(
                    'Welcome Back!',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    'Enter your phone number to continue',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 48.0),
              
              // Phone Number Input
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _phoneNumberController,
                      keyboardType: TextInputType.phone,
                      enabled: !_isLoading,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11), // 11 digits for BD numbers (01XXXXXXXXX)
                      ],
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your phone number';
                        }
                        if (!value.startsWith('01') || value.length != 11) {
                          return 'Please enter a valid 11-digit BD number starting with 01';
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: 'Phone Number',
                        hintText: '1234567890',
                        prefix: const Padding(
                          padding: EdgeInsets.only(right: 8.0, top: 16.0),
                          child: Text('+880', style: TextStyle(fontSize: 16, color: Colors.black87)),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: BorderSide(
                      color: theme.primaryColor,
                      width: 2.0,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 18.0,
                  ),
                      ),
                      style: const TextStyle(fontSize: 16.0, letterSpacing: 0.5),
                      textInputAction: TextInputAction.done,
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 8.0),
                      Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Colors.red[700],
                          fontSize: 13.0,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              
              const SizedBox(height: 32.0),
              
              // Login Button
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Continue',
                        style: TextStyle(
                          fontSize: 16.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
              
              const SizedBox(height: 24.0),
              
              // Terms and Conditions
              Text(
                'By continuing, you agree to our Terms of Service and Privacy Policy',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPhoneNumber(String phoneNumber) {
    // Remove all non-digit characters
    String digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    
    // Ensure number starts with 0 and has 11 digits
    if (digits.startsWith('0') && digits.length == 11) {
      return '+88$digits';  // +8801XXXXXXXXX
    }
    // If already starts with 1, add +880
    if (digits.startsWith('1') && digits.length == 10) {
      return '+880$digits';
    }
    // If already has country code, just ensure it's properly formatted
    if (digits.startsWith('880') && digits.length == 13) {
      return '+$digits';
    }
    // Default case - just add +880
    return '+880${digits.length >= 11 ? digits.substring(digits.length - 11) : digits}';
  }

  bool _validatePhoneNumber(String phoneNumber) {
    // Validation for Bangladesh phone numbers
    // Accepts: +8801XXXXXXXXX or 01XXXXXXXXX or 1XXXXXXXXX
    final phoneRegex = RegExp(r'^(\+?88)?01[3-9]\d{8}$');
    return phoneRegex.hasMatch(phoneNumber);
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final phoneNumber = _formatPhoneNumber(_phoneNumberController.text);
    
    if (!_validatePhoneNumber(phoneNumber)) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Please enter a valid 11-digit BD number starting with 01';
      });
      return;
    }

    // Bypass OTP for test number 0123456789
    if (phoneNumber.endsWith('880123456789') || phoneNumber == '0123456789' || phoneNumber == '123456789') {
      try {
        // Sign in with test credentials
        await FirebaseAuth.instance.signInAnonymously();
        
        if (mounted) {
          // Navigate to home screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => RiderHomeScreen(),
            ),
          );
        }
        return;
      } catch (e) {
        if (mounted) {
          setState(() => _errorMessage = 'Test login failed: $e');
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-retrieval or instant verification
          try {
            await FirebaseAuth.instance.signInWithCredential(credential);
            // Handle successful login (navigate to home screen, etc.)
            if (mounted) {
              Navigator.of(context).pushReplacementNamed('/home');
            }
          } catch (e) {
            if (mounted) {
              setState(() => _errorMessage = 'Failed to sign in automatically. Please try again.');
            }
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          String errorMessage = 'Verification failed';
          if (e.code == 'invalid-phone-number') {
            errorMessage = 'The provided phone number is not valid.';
          } else if (e.code == 'too-many-requests') {
            errorMessage = 'Too many requests. Please try again later.';
          }
          
          if (mounted) {
            setState(() => _errorMessage = errorMessage);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(errorMessage)),
            );
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => RiderVerificationScreen(
                  verificationId: verificationId,
                  phoneNumber: phoneNumber,
                ),
              ),
            );
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          // Auto-retrieval timeout - just log for now
          debugPrint('SMS auto-retrieval timed out');
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'An error occurred. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _phoneNumberController.dispose();
    super.dispose();
  }
}