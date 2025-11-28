// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/social_login_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/micro_interactions.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

/// Login Screen for user authentication
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isAuthenticating = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isAuthenticating = true);

    try {
      final authProvider = context.read<AuthProvider>();

      final result = await authProvider.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (result == null) {
        if (mounted) {
          AppRouter.pushNamedAndRemoveUntil(
            context,
            AppRouter.dashboardRoute,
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

  Future<void> _handleGoogleLogin() async {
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
          // Existing user - go to dashboard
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
            content: Text('Google Sign-In failed: ${e.toString()}'),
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

  Future<void> _handleAppleLogin() async {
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
          AppRouter.dashboardRoute,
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
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient, // Use time-based gradient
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

                      // Logo and Title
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
                                  Icons.school,
                                  size: 40,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingL),
                          AppTheme.gradientText(
                            'Welcome to Flaire',
                            style: ResponsiveTypography.headline1(context),
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          Text(
                            'Your AI-powered study companion',
                            style: glassTextStyle(
                              ResponsiveTypography.body1(context),
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),

                      const SizedBox(height: AppTheme.spacingXXL),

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
                          if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                              .hasMatch(value)) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: AppTheme.spacingL),

                      // Password Field
                      CustomTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Enter your password',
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
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your password';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: AppTheme.spacingM),

                      // Remember Me and Forgot Password
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              children: [
                                MicroInteractions.smoothToggle(
                                  value: _rememberMe,
                                  onChanged: (value) {
                                    setState(() {
                                      _rememberMe = value;
                                    });
                                  },
                                ),
                                const SizedBox(width: AppTheme.spacingS),
                                Flexible(
                                  child: Text(
                                    'Remember me',
                                    style: glassTextStyle(
                                      ResponsiveTypography.body2(context),
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          MicroInteractions.pressableScale(
                            onPressed: () {
                              AppRouter.pushNamed(
                                  context, AppRouter.forgotPasswordRoute);
                            },
                            child: Text(
                              'Forgot Password?',
                              style: glassTextStyle(
                                ResponsiveTypography.body2(context),
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppTheme.spacingXL),

                      // Login Button with Glass Design
                      GlassButton(
                        onPressed: _isAuthenticating ? () {} : _handleLogin,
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
                                'Sign In',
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

                      // Google Login Button
                      Opacity(
                        opacity: _isAuthenticating ? 0.5 : 1.0,
                        child: SocialLoginButton(
                          onPressed: () {
                            if (!_isAuthenticating) {
                              _handleGoogleLogin();
                            }
                          },
                          text: _isAuthenticating
                              ? 'Signing in...'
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
                                  onPressed: _handleAppleLogin,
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
                                arguments: {'isSignUp': false},
                              );
                            }
                          },
                          text: _isAuthenticating
                              ? 'Signing in...'
                              : 'Continue with Phone',
                          icon: Icons.phone_android,
                          backgroundColor: AppTheme.primaryColor,
                          textColor: Colors.white,
                          borderColor: AppTheme.primaryColor,
                        ),
                      ),

                      const SizedBox(height: AppTheme.spacingXL),

                      // Sign Up Link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account? ",
                            style: glassTextStyle(
                              ResponsiveTypography.body2(context),
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                          GlassTextButton(
                            onPressed: () {
                              AppRouter.pushNamed(
                                  context, AppRouter.signupRoute);
                            },
                            child: Text(
                              'Sign Up',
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
