import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/auth_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/social_login_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/micro_interactions.dart';
import '../../config/responsive_typography.dart';
import '../../l10n/app_localizations.dart';
import '../multilingual/language_settings_screen.dart';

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

  // SharedPreferences keys for Remember Me
  static const String _rememberMeKey = 'remember_me';
  static const String _savedEmailKey = 'saved_email';

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  /// Load saved email if "Remember Me" was previously checked
  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(_rememberMeKey) ?? false;
    final savedEmail = prefs.getString(_savedEmailKey) ?? '';

    if (rememberMe && savedEmail.isNotEmpty) {
      setState(() {
        _rememberMe = true;
        _emailController.text = savedEmail;
      });
    }
  }

  /// Save or clear credentials based on Remember Me selection
  Future<void> _saveCredentials() async {
    final prefs = await SharedPreferences.getInstance();

    if (_rememberMe) {
      // Save email for auto-fill on next login
      await prefs.setBool(_rememberMeKey, true);
      await prefs.setString(_savedEmailKey, _emailController.text.trim());
    } else {
      // Clear saved credentials
      await prefs.setBool(_rememberMeKey, false);
      await prefs.remove(_savedEmailKey);
    }
  }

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
        // ✅ Login successful - save credentials based on Remember Me state
        await _saveCredentials();

        if (mounted) {
          // 🔐 Check if user is super admin
          final userEmail = _emailController.text.trim();
          if (AppRouter.isSuperAdmin(userEmail)) {
            AppRouter.pushNamedAndRemoveUntil(
              context,
              AppRouter.superAdminRoute,
            );
          } else {
            AppRouter.pushNamedAndRemoveUntil(
              context,
              AppRouter.dashboardRoute,
            );
          }
        }
      } else if (result == 'PENDING_PARENTAL_CONSENT') {
        // 🔒 COPPA: Account pending parental consent
        if (mounted) {
          final user = authProvider.user;
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/pending-consent',
            (route) => false,
            arguments: {
              'userId': user?.id,
              'parentEmail': user?.parentEmail,
            },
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
        } else if (user != null && AppRouter.isSuperAdmin(user.email)) {
          // 🔐 Super admin - go to admin dashboard
          AppRouter.pushNamedAndRemoveUntil(
            context,
            AppRouter.superAdminRoute,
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
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          // 🎨 Rich gradient background matching onboarding/splash theme
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1A1A2E), // Deep navy base
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.7),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.6),
              const Color(0xFF16213E), // Rich dark blue
            ],
            stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Main content
              Padding(
                padding: const EdgeInsets.only(
                    bottom: 80), // Space for language button
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppTheme.spacingL),
                    child: GlassCard(
                      margin: const EdgeInsets.symmetric(
                          vertical: AppTheme.spacingXL),
                      padding: const EdgeInsets.all(AppTheme.spacingXL),
                      borderRadius: 28,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: AppTheme.spacingL),

                            // Logo and Title (simplified without heavy BackdropFilter)
                            Column(
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.4),
                                        Colors.white.withValues(alpha: 0.15),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.radiusXL),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.4),
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withValues(alpha: 0.3),
                                        blurRadius: 20,
                                        spreadRadius: 5,
                                      ),
                                    ],
                                  ),
                                  child: ShaderMask(
                                    shaderCallback: (bounds) => LinearGradient(
                                      colors: [
                                        Theme.of(context).colorScheme.primary,
                                        Theme.of(context).colorScheme.secondary,
                                      ],
                                    ).createShader(bounds),
                                    child: const Icon(
                                      Icons.school,
                                      size: 40,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spacingL),
                                AppTheme.gradientText(
                                  l10n?.welcomeToFlaire ?? 'Welcome to Flaire',
                                  style:
                                      ResponsiveTypography.headline1(context),
                                ),
                                const SizedBox(height: AppTheme.spacingS),
                                Text(
                                  l10n?.aiStudyCompanion ??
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
                              label: l10n?.email ?? 'Email',
                              hint: l10n?.enterEmail ??
                                  'Enter your email address',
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

                            const SizedBox(height: AppTheme.spacingL),

                            // Password Field
                            CustomTextField(
                              controller: _passwordController,
                              label: l10n?.password ?? 'Password',
                              hint:
                                  l10n?.enterPassword ?? 'Enter your password',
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
                                  return l10n?.pleaseEnterPassword ??
                                      'Please enter your password';
                                }
                                if (value.length < 6) {
                                  return l10n?.passwordMinLength ??
                                      'Password must be at least 6 characters';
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
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _rememberMe = !_rememberMe;
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                        horizontal: 4,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          MicroInteractions.smoothToggle(
                                            value: _rememberMe,
                                            onChanged: (value) {
                                              setState(() {
                                                _rememberMe = value;
                                              });
                                            },
                                          ),
                                          const SizedBox(
                                              width: AppTheme.spacingS),
                                          Flexible(
                                            child: Text(
                                              l10n?.rememberMe ?? 'Remember me!',
                                              style: glassTextStyle(
                                                ResponsiveTypography.body2(
                                                    context),
                                                color: Colors.white
                                                    .withValues(alpha: 0.9),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                MicroInteractions.pressableScale(
                                  onPressed: () {
                                    AppRouter.pushNamed(
                                        context, AppRouter.forgotPasswordRoute);
                                  },
                                  child: Text(
                                    l10n?.forgotPassword ?? 'Forgot Password?',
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
                              onPressed:
                                  _isAuthenticating ? () {} : _handleLogin,
                              padding: const EdgeInsets.symmetric(
                                vertical: AppTheme.spacingM,
                              ),
                              child: _isAuthenticating
                                  ? SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      l10n?.signIn ?? 'Sign In',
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
                                    l10n?.orText ?? 'OR',
                                    style: glassTextStyle(
                                      ResponsiveTypography.body2(context),
                                      color:
                                          Colors.white.withValues(alpha: 0.7),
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
                                    ? l10n?.signingIn ?? 'Signing in...'
                                    : l10n?.continueWithGoogle ??
                                        'Continue with Google',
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
                                        text: l10n?.continueWithApple ??
                                            'Continue with Apple',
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
                                    ? l10n?.signingIn ?? 'Signing in...'
                                    : l10n?.continueWithPhone ??
                                        'Continue with Phone',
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
                                  l10n?.dontHaveAccount ??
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
                                    l10n?.signup ?? 'Sign Up',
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
                ), // Close SingleChildScrollView
              ), // Close Padding
              // 🌐 Glassmorphic Language Selector Button - Bottom Left Position
              Positioned(
                bottom: 24,
                left: 24,
                child: _buildGlassmorphicLanguageButton(context, l10n),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build a beautiful glassmorphic language selector button
  Widget _buildGlassmorphicLanguageButton(
      BuildContext context, AppLocalizations? l10n) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          debugPrint('🌐 Language button tapped!');
          try {
            debugPrint('🌐 Attempting to navigate to language settings...');
            debugPrint('🌐 Using direct MaterialPageRoute navigation');

            // Use direct navigation instead of named route
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const LanguageSettingsScreen(),
              ),
            );

            debugPrint('🌐 Navigation completed or dismissed');
          } catch (e, stackTrace) {
            debugPrint('❌ Navigation error: $e');
            debugPrint('❌ Stack trace: $stackTrace');
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error opening language settings: $e'),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 5),
                ),
              );
            }
          }
        },
        borderRadius: BorderRadius.circular(16),
        splashColor: Colors.white.withValues(alpha: 0.2),
        highlightColor: Colors.white.withValues(alpha: 0.1),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.25),
                    Colors.white.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.1),
                    blurRadius: 10,
                    spreadRadius: -2,
                    offset: const Offset(-2, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated globe icon with gradient
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        Color(0xFF6366F1), // Indigo
                        Color(0xFF8B5CF6), // Violet
                        Color(0xFFEC4899), // Pink
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ).createShader(bounds),
                    child: const Icon(
                      Icons.language_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Current language code
                  Text(
                    _getCurrentLanguageCode(context),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.95),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Get the current language code for display
  String _getCurrentLanguageCode(BuildContext context) {
    final locale = Localizations.localeOf(context);
    switch (locale.languageCode) {
      case 'es':
        return 'ES';
      case 'fr':
        return 'FR';
      case 'de':
        return 'DE';
      case 'zh':
        return '中';
      case 'ja':
        return '日';
      case 'pt':
        return 'PT';
      case 'ar':
        return 'ع';
      default:
        return 'EN';
    }
  }
}
