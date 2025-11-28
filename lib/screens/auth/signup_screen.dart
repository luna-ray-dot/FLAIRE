// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/micro_interactions.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/social_login_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/auth/password_strength_indicator.dart';
import '../../utils/input_validator.dart';

/// Sign Up Screen for user registration
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeToTerms = false;
  bool _isAuthenticating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Terms and Conditions'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isAuthenticating = true);

    try {
      final authProvider = context.read<AuthProvider>();

      final result = await authProvider.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _nameController.text.trim(),
      );

      if (result == null) {
        if (mounted) {
          // Navigate to email verification screen after successful signup
          AppRouter.pushNamedAndRemoveUntil(
            context,
            AppRouter.emailVerificationRoute,
          );
        }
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
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  Future<void> _handleGoogleSignUp() async {
    if (_isAuthenticating) return; // Prevent multiple clicks

    setState(() => _isAuthenticating = true);

    try {
      final authProvider = context.read<AuthProvider>();

      final result = await authProvider.signInWithGoogle();

      if (!mounted) return;

      if (result == null) {
        // Success - check if user needs onboarding
        await authProvider.refreshUser();

        if (!mounted) return;

        final user = authProvider.user;
        if (user != null && !user.onboardingCompleted) {
          // New user - go to onboarding
          AppRouter.pushNamedAndRemoveUntil(
            context,
            AppRouter.onboardingRoute,
          );
        } else {
          // Existing user (signed up before) - go to dashboard
          AppRouter.pushNamedAndRemoveUntil(
            context,
            AppRouter.dashboardRoute,
          );
        }
      } else {
        // Error occurred
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Google Sign-Up failed: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  Future<void> _handleAppleSignUp() async {
    final authProvider = context.read<AuthProvider>();

    // Check if Apple Sign-In is available
    final isAvailable = await authProvider.isAppleSignInAvailable();
    if (!isAvailable) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Apple Sign-In is only available on iOS 13+ and macOS 10.15+'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
      return;
    }

    final result = await authProvider.signInWithApple();

    if (result == null) {
      if (mounted) {
        AppRouter.pushNamedAndRemoveUntil(
          context,
          AppRouter.onboardingRoute,
        );
      }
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
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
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

                      // Title
                      Center(
                        child: AppTheme.gradientText(
                          'Join Flaire',
                          style: ResponsiveTypography.headline1(context),
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingS),
                      Text(
                        'Create your account to start your AI-powered learning journey',
                        style: glassTextStyle(
                          ResponsiveTypography.body1(context),
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: AppTheme.spacingXXL),

                      // Name Field
                      CustomTextField(
                        controller: _nameController,
                        label: 'Full Name',
                        hint: 'Enter your full name',
                        prefixIcon: Icons.person_outlined,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your name';
                          }
                          if (value.length < 2) {
                            return 'Name must be at least 2 characters';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: AppTheme.spacingL),

                      // Email Field
                      CustomTextField(
                        controller: _emailController,
                        label: 'Email',
                        hint: 'Enter your email address',
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_outlined,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }

                          // Use validator with typo correction
                          if (!InputValidator.validateEmail(value)) {
                            return 'Please enter a valid email address';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: AppTheme.spacingL),

                      // Password Field
                      CustomTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Create a strong password',
                        obscureText: _obscurePassword,
                        prefixIcon: Icons.lock_outlined,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        onChanged: (value) {
                          // Trigger rebuild to update password strength indicator
                          setState(() {});
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a password';
                          }

                          // Use comprehensive validator
                          final result = InputValidator.validatePassword(value);
                          return result.isValid ? null : result.message;
                        },
                      ),

                      // Password Strength Indicator
                      if (_passwordController.text.isNotEmpty) ...[
                        const SizedBox(height: AppTheme.spacingM),
                        PasswordStrengthIndicator(
                          password: _passwordController.text,
                          showLabel: true,
                          showHint: true,
                        ),
                      ],

                      const SizedBox(height: AppTheme.spacingL),

                      // Confirm Password Field
                      CustomTextField(
                        controller: _confirmPasswordController,
                        label: 'Confirm Password',
                        hint: 'Confirm your password',
                        obscureText: _obscureConfirmPassword,
                        prefixIcon: Icons.lock_outlined,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please confirm your password';
                          }
                          if (value != _passwordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: AppTheme.spacingL),

                      // Terms and Conditions
                      Row(
                        children: [
                          Checkbox(
                            value: _agreeToTerms,
                            onChanged: (value) {
                              MicroInteractions.haptic(
                                  HapticFeedbackType.selection);
                              setState(() {
                                _agreeToTerms = value ?? false;
                              });
                            },
                          ),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: glassTextStyle(
                                  ResponsiveTypography.body2(context),
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                                children: [
                                  const TextSpan(text: 'I agree to the '),
                                  TextSpan(
                                    text: 'Terms and Conditions',
                                    style: glassTextStyle(
                                      ResponsiveTypography.body2(context),
                                      color: Colors.white,
                                    ).copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const TextSpan(text: ' and '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    style: glassTextStyle(
                                      ResponsiveTypography.body2(context),
                                      color: Colors.white,
                                    ).copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppTheme.spacingXL),

                      // Sign Up Button with Glass Design
                      GlassButton(
                        onPressed: _isAuthenticating ? () {} : _handleSignUp,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppTheme.spacingM,
                        ),
                        child: _isAuthenticating
                            ? SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Text(
                                'Create Account',
                                style: glassTextStyle(
                                  ResponsiveTypography.label1(context),
                                  color: Colors.white,
                                ),
                              ),
                      ),

                      const SizedBox(height: AppTheme.spacingL),

                      // Divider
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.spacingM),
                            child: Text(
                              'OR',
                              style: glassTextStyle(
                                ResponsiveTypography.body2(context),
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppTheme.spacingL),

                      // Google Sign Up Button
                      Opacity(
                        opacity: _isAuthenticating ? 0.5 : 1.0,
                        child: SocialLoginButton(
                          onPressed: () {
                            if (!_isAuthenticating) {
                              _handleGoogleSignUp();
                            }
                          },
                          text: _isAuthenticating
                              ? 'Signing up...'
                              : 'Continue with Google',
                          icon: Icons.g_mobiledata,
                          backgroundColor: Colors.white,
                          textColor: AppTheme.textPrimary,
                          borderColor: AppTheme.borderColor,
                        ),
                      ),

                      const SizedBox(height: AppTheme.spacingM),

                      // Apple Sign-In Button
                      FutureBuilder<bool>(
                        future: context
                            .read<AuthProvider>()
                            .isAppleSignInAvailable(),
                        builder: (context, snapshot) {
                          if (snapshot.data == true) {
                            return Column(
                              children: [
                                SocialLoginButton(
                                  onPressed: _handleAppleSignUp,
                                  text: 'Continue with Apple',
                                  icon: Icons.apple,
                                  backgroundColor: Colors.black,
                                  textColor: Colors.white,
                                  borderColor: Colors.black,
                                ),
                                const SizedBox(height: AppTheme.spacingM),
                              ],
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),

                      // Phone Authentication Button
                      Opacity(
                        opacity: _isAuthenticating ? 0.5 : 1.0,
                        child: SocialLoginButton(
                          onPressed: () {
                            if (!_isAuthenticating) {
                              AppRouter.pushNamed(
                                context,
                                AppRouter.phoneAuthRoute,
                                arguments: {'isSignUp': true},
                              );
                            }
                          },
                          text: _isAuthenticating
                              ? 'Signing up...'
                              : 'Continue with Phone',
                          icon: Icons.phone_android,
                          backgroundColor: AppTheme.primaryColor,
                          textColor: Colors.white,
                          borderColor: AppTheme.primaryColor,
                        ),
                      ),

                      const SizedBox(height: AppTheme.spacingXL),

                      // Sign In Link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              'Already have an account? ',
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
                              'Sign In',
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
