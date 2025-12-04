// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/ui/glass_card.dart';

/// Forgot Password Screen for password reset
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _emailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleResetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();

    final result = await authProvider.sendPasswordResetEmail(
      _emailController.text.trim(),
    );

    if (result == null) {
      setState(() {
        _emailSent = true;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          l10n?.resetPassword ?? 'Reset Password',
          style: ResponsiveTypography.headline1(context),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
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
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              child: GlassCard(
                margin:
                    const EdgeInsets.symmetric(vertical: AppTheme.spacingXL),
                padding: const EdgeInsets.all(AppTheme.spacingXL),
                borderRadius: 28,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: AppTheme.spacingL),

                      // Icon
                      Center(
                        child: ClipRRect(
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
                                Icons.lock_reset,
                                size: 40,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: AppTheme.spacingXL),

                      // Title
                      Text(
                        _emailSent
                            ? (l10n?.checkYourEmail ?? 'Check Your Email')
                            : (l10n?.forgotPassword ?? 'Forgot Password?'),
                        style: glassTextStyle(
                          ResponsiveTypography.headline1(context),
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: AppTheme.spacingM),

                      // Description
                      Text(
                        _emailSent
                            ? (l10n?.passwordResetSentDescription ??
                                'We\'ve sent a password reset link to your email address. Please check your inbox and follow the instructions to reset your password.')
                            : (l10n?.passwordResetDescription ??
                                'Don\'t worry! Enter your email address and we\'ll send you a link to reset your password.'),
                        style: glassTextStyle(
                          ResponsiveTypography.body1(context),
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: AppTheme.spacingXXL),

                      if (!_emailSent) ...[
                        // Email Field
                        CustomTextField(
                          controller: _emailController,
                          label: l10n?.email ?? 'Email',
                          hint: l10n?.enterEmail ?? 'Enter your email address',
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: Icons.email_outlined,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n?.pleaseEnterEmail ??
                                  'Please enter your email';
                            }
                            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                .hasMatch(value)) {
                              return l10n?.pleaseEnterValidEmail ??
                                  'Please enter a valid email';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: AppTheme.spacingXL),

                        // Reset Password Button with Glass Design
                        Consumer<AuthProvider>(
                          builder: (context, authProvider, child) {
                            return authProvider.isLoading
                                ? Center(
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : GlassButton(
                                    onPressed: _handleResetPassword,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppTheme.spacingM,
                                    ),
                                    child: Text(
                                      l10n?.sendResetLink ?? 'Send Reset Link',
                                      style: glassTextStyle(
                                        ResponsiveTypography.label1(context),
                                        color: Colors.white,
                                      ),
                                    ),
                                  );
                          },
                        ),
                      ] else ...[
                        // Success State
                        Container(
                          padding: const EdgeInsets.all(AppTheme.spacingL),
                          decoration: BoxDecoration(
                            color: AppTheme.successColor.withValues(alpha: 0.1),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusL),
                            border: Border.all(
                              color:
                                  AppTheme.successColor.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                size: 48,
                                color: AppTheme.successColor,
                              ),
                              const SizedBox(height: AppTheme.spacingM),
                              Text(
                                l10n?.emailSentSuccessfully ??
                                    'Email Sent Successfully!',
                                style: AppTheme.headline6.copyWith(
                                  color: AppTheme.successColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppTheme.spacingS),
                              Text(
                                l10n?.checkEmailAndResetPassword ??
                                    'Please check your email and follow the instructions to reset your password.',
                                style: AppTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppTheme.spacingXL),

                        // Resend Email Button
                        OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _emailSent = false;
                            });
                          },
                          child: Text(l10n?.resendEmail ?? 'Resend Email'),
                        ),
                      ],

                      const SizedBox(height: AppTheme.spacingXL),

                      // Back to Login
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              '${l10n?.rememberYourPassword ?? 'Remember your password?'} ',
                              style: glassTextStyle(
                                ResponsiveTypography.body2(context),
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          GlassTextButton(
                            onPressed: () {
                              AppRouter.pushNamed(
                                  context, AppRouter.loginRoute);
                            },
                            child: Text(
                              l10n?.signIn ?? 'Sign In',
                              style: glassTextStyle(
                                ResponsiveTypography.body2(context),
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
