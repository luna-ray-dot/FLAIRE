import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

/// Email verification screen shown after user registration
/// Checks verification status periodically and allows resending email
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  Timer? _verificationCheckTimer;
  bool _isCheckingVerification = false;
  bool _isResendingEmail = false;
  String? _statusMessage;
  DateTime? _lastResendTime;

  // Check verification status every 3 seconds
  static const Duration _checkInterval = Duration(seconds: 3);
  static const Duration _resendCooldown = Duration(seconds: 60);

  @override
  void initState() {
    super.initState();
    _startVerificationCheck();
  }

  @override
  void dispose() {
    _verificationCheckTimer?.cancel();
    super.dispose();
  }

  /// Start periodic check for email verification status
  void _startVerificationCheck() {
    _verificationCheckTimer = Timer.periodic(_checkInterval, (_) async {
      await _checkEmailVerified();
    });
  }

  /// Check if email has been verified
  Future<void> _checkEmailVerified() async {
    if (_isCheckingVerification) return;

    setState(() {
      _isCheckingVerification = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();
      final isVerified = await authProvider.checkEmailVerified();

      if (isVerified) {
        _verificationCheckTimer?.cancel();

        if (mounted) {
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Email verified successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          // AuthProvider will automatically navigate to onboarding/dashboard
          // because isEmailVerified becomes true
        }
      }
    } catch (e) {
      print('Error checking verification: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingVerification = false;
        });
      }
    }
  }

  /// Resend verification email with cooldown
  Future<void> _resendVerificationEmail() async {
    // Check cooldown
    if (_lastResendTime != null) {
      final timeSinceLastResend = DateTime.now().difference(_lastResendTime!);
      if (timeSinceLastResend < _resendCooldown) {
        final remainingSeconds =
            _resendCooldown.inSeconds - timeSinceLastResend.inSeconds;
        setState(() {
          _statusMessage =
              'Please wait $remainingSeconds seconds before resending';
        });
        return;
      }
    }

    setState(() {
      _isResendingEmail = true;
      _statusMessage = null;
    });

    try {
      final authProvider = context.read<AuthProvider>();
      final error = await authProvider.resendEmailVerification();

      if (error == null) {
        setState(() {
          _lastResendTime = DateTime.now();
          _statusMessage = '✅ Verification email sent! Check your inbox.';
        });

        // Clear message after 5 seconds
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) {
            setState(() {
              _statusMessage = null;
            });
          }
        });
      } else {
        setState(() {
          _statusMessage = '❌ $error';
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Failed to send email: $e';
      });
    } finally {
      setState(() {
        _isResendingEmail = false;
      });
    }
  }

  /// Manual check button
  Future<void> _manualCheckVerification() async {
    await _checkEmailVerified();

    if (mounted) {
      final authProvider = context.read<AuthProvider>();
      final isVerified = await authProvider.checkEmailVerified();
      if (!isVerified) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email not verified yet. Please check your inbox.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  /// Sign out and return to login
  Future<void> _signOut() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.signOut();
    // AuthProvider will automatically navigate to login screen
  }

  @override
  Widget build(BuildContext context) {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    final email = user?.email ?? 'your email';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify Your Email'),
        automaticallyImplyLeading: false, // Remove back button
        actions: [
          TextButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout, color: Colors.white),
            label:
                const Text('Sign Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Email icon
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.email_outlined,
                    size: 80,
                    color: Theme.of(context).primaryColor,
                  ),
                ),

                const SizedBox(height: 32),

                // Title
                Text(
                  'Check Your Email',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 16),

                // Instructions
                Text(
                  'We\'ve sent a verification link to:',
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 8),

                // Email address
                Text(
                  email,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 24),

                // Instructions
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Click the link in the email to verify your account. Once verified, you\'ll be automatically redirected.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 32),

                // Status message
                if (_statusMessage != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: _statusMessage!.startsWith('✅')
                          ? Colors.green.withValues(alpha: 0.1)
                          : Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _statusMessage!.startsWith('✅')
                            ? Colors.green
                            : Colors.orange,
                      ),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: TextStyle(
                        color: _statusMessage!.startsWith('✅')
                            ? Colors.green[700]
                            : Colors.orange[700],
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                // Checking status indicator
                if (_isCheckingVerification)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Checking verification status...',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),

                // Manual check button
                OutlinedButton.icon(
                  onPressed:
                      _isCheckingVerification ? null : _manualCheckVerification,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Check Status Now'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 16),
                  ),
                ),

                const SizedBox(height: 16),

                // Resend email button
                ElevatedButton.icon(
                  onPressed:
                      _isResendingEmail ? null : _resendVerificationEmail,
                  icon: _isResendingEmail
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.send),
                  label:
                      Text(_isResendingEmail ? 'Sending...' : 'Resend Email'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 16),
                  ),
                ),

                const SizedBox(height: 32),

                // Help text
                Text(
                  'Didn\'t receive the email?',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                Text(
                  '• Check your spam folder\n• Make sure the email address is correct\n• Wait a few minutes and try resending',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
