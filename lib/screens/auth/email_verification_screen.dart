import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

/// Email verification screen shown after user registration
/// Matches the beautiful UI design of the login screen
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
          final l10n = AppLocalizations.of(context)!;
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ ${l10n.emailVerifiedSuccessfully}'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusL),
              ),
            ),
          ); // AuthProvider will automatically navigate to onboarding/dashboard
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
    final l10n = AppLocalizations.of(context)!;
    // Check cooldown
    if (_lastResendTime != null) {
      final timeSinceLastResend = DateTime.now().difference(_lastResendTime!);
      if (timeSinceLastResend < _resendCooldown) {
        final remainingSeconds =
            _resendCooldown.inSeconds - timeSinceLastResend.inSeconds;
        setState(() {
          _statusMessage = '⏳ ${l10n.pleaseWaitSeconds(remainingSeconds)}';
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
          _statusMessage = '✅ ${l10n.verificationEmailSent}';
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
        _statusMessage = '❌ ${l10n.failedToSendVerificationEmail}: $e';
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
      final l10n = AppLocalizations.of(context)!;
      final authProvider = context.read<AuthProvider>();
      final isVerified = await authProvider.checkEmailVerified();
      if (!isVerified) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.emailNotVerifiedYet),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusL),
            ),
          ),
        );
      }
    }
  }

  /// Sign out and return to login
  Future<void> _signOut() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.signOut();

    // Navigate to login screen
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/login',
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    final email = user?.email ?? 'your email';
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              child: GlassCard(
                margin: const EdgeInsets.symmetric(vertical: AppTheme.spacingL),
                padding: const EdgeInsets.all(AppTheme.spacingL),
                borderRadius: 28,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: AppTheme.spacingM),

                    // Email Icon with Glass Effect (matching login screen style)
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusXL),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.3),
                                    Colors.white.withValues(alpha: 0.1),
                                  ],
                                ),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusXL),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.email_outlined,
                                size: 40,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingM),

                        // Title with gradient text
                        AppTheme.gradientText(
                          l10n.verifyYourEmail,
                          style: ResponsiveTypography.headline1(context),
                        ),
                        const SizedBox(height: AppTheme.spacingS),

                        // Subtitle
                        Text(
                          l10n.weSentVerificationLink,
                          style: glassTextStyle(
                            ResponsiveTypography.body1(context),
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppTheme.spacingS),

                        // Email address with gradient
                        AppTheme.gradientText(
                          email,
                          style:
                              ResponsiveTypography.headline3(context).copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Instructions
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingL),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        '💡 ${l10n.verificationInstructions}',
                        style: glassTextStyle(
                          ResponsiveTypography.body2(context),
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Status message
                    if (_statusMessage != null)
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spacingL),
                        margin:
                            const EdgeInsets.only(bottom: AppTheme.spacingL),
                        decoration: BoxDecoration(
                          color: _statusMessage!.startsWith('✅')
                              ? Colors.green.withValues(alpha: 0.2)
                              : _statusMessage!.startsWith('⏳')
                                  ? Colors.blue.withValues(alpha: 0.2)
                                  : Colors.orange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppTheme.radiusL),
                          border: Border.all(
                            color: _statusMessage!.startsWith('✅')
                                ? Colors.green.withValues(alpha: 0.5)
                                : _statusMessage!.startsWith('⏳')
                                    ? Colors.blue.withValues(alpha: 0.5)
                                    : Colors.orange.withValues(alpha: 0.5),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          _statusMessage!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                    // Checking status indicator
                    if (_isCheckingVerification)
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spacingM),
                        margin:
                            const EdgeInsets.only(bottom: AppTheme.spacingL),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppTheme.radiusL),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              l10n.checkingVerificationStatus,
                              style: glassTextStyle(
                                ResponsiveTypography.body2(context),
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Manual check button (glass style)
                    GestureDetector(
                      onTap: _isCheckingVerification
                          ? null
                          : _manualCheckVerification,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingXL,
                          vertical: AppTheme.spacingL,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.2),
                              Colors.white.withValues(alpha: 0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(AppTheme.radiusL),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.refresh,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                            const SizedBox(width: AppTheme.spacingS),
                            Text(
                              l10n.checkStatusNow,
                              style: glassTextStyle(
                                ResponsiveTypography.label1(context),
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Resend email button (primary glass button)
                    GestureDetector(
                      onTap:
                          _isResendingEmail ? null : _resendVerificationEmail,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingXL,
                          vertical: AppTheme.spacingL,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.3),
                              Colors.white.withValues(alpha: 0.15),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(AppTheme.radiusL),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.1),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isResendingEmail)
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              )
                            else
                              const Icon(
                                Icons.send,
                                color: Colors.white,
                              ),
                            const SizedBox(width: AppTheme.spacingS),
                            Text(
                              _isResendingEmail
                                  ? l10n.sending
                                  : l10n.resendVerificationEmail,
                              style: glassTextStyle(
                                ResponsiveTypography.label1(context),
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Help text
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingL),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            l10n.didntReceiveEmail,
                            style: glassTextStyle(
                              ResponsiveTypography.body2(context),
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          Text(
                            l10n.verificationHelpText,
                            style: glassTextStyle(
                              ResponsiveTypography.caption1(context),
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppTheme.spacingM),

                    // Sign out button
                    TextButton.icon(
                      onPressed: _signOut,
                      icon: Icon(
                        Icons.logout,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                      label: Text(
                        l10n.signOut,
                        style: glassTextStyle(
                          ResponsiveTypography.body2(context),
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppTheme.spacingM),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
