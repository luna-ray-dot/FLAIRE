import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
// Firebase and Hive are initialized in main.dart

import 'config/theme.dart';
import 'navigation/app_router.dart';
import 'core/services/service_registry.dart';
import 'core/providers/optimized_providers.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/language_provider.dart';
import 'providers/gamification_provider.dart';
import 'l10n/app_localizations.dart';
import 'services/performance_service.dart';
import 'services/sound_service.dart';
import 'services/accessibility_service.dart';
import 'services/multilingual_service.dart';
import 'services/offline_mode_service.dart';
import 'services/mobile_first_service.dart';
import 'services/user_session_service.dart';
import 'services/background/background_service_manager.dart';
import 'services/user_notification_listener.dart';
import 'services/rag_flashcard_service.dart';
import 'config/ai_config.dart';
import 'utils/logger.dart';
import 'main.dart' show globalNavigatorKey; // Import global navigator key

// Commented out unused imports - uncomment as needed
// import 'providers/gradient_theme_provider.dart';
// import 'providers/user_provider.dart';
// import 'providers/study_provider.dart';
// import 'providers/flashcards_provider.dart';
// import 'providers/exam_provider.dart';
// import 'providers/review_provider.dart';
// import 'providers/analytics_provider.dart';
// import 'providers/chat_provider.dart';
// import 'providers/document_provider.dart';
// import 'providers/timetable_provider.dart';
// import 'providers/achievement_provider.dart';
// import 'providers/notification_provider.dart';
// import 'providers/enhanced_battle_provider.dart';
// import 'providers/battle_provider.dart';
// import 'providers/groups/advanced_group_provider.dart';
// import 'services/integration_service.dart';
// import 'services/sounds/sound_manager.dart';
// import 'services/ui_integration_service.dart';
// import 'services/performance_service.dart';
// import 'services/chatgpt_service_v2.dart';
// import 'services/database_service.dart';
// import 'services/pdf_processing_service.dart';
// import 'services/sound_service.dart';
// import 'services/advanced_ai_service.dart';
// import 'services/enhanced_gamification_service.dart';
// import 'services/mobile_first_service.dart';
// import 'services/audio_learning_service.dart';
// import 'services/enhanced_social_service.dart';
// import 'services/accessibility_service.dart';
// import 'services/multilingual_service.dart';
// import 'services/offline_mode_service.dart';
// import 'services/advanced_study_tools_service.dart';
// import 'services/memory_techniques_service.dart';
// import 'services/ai_service.dart';
// import 'services/enhanced_battle_service.dart';
// import 'services/study_materials_service.dart';
// import 'services/grading_service.dart';
// import 'services/xp_service.dart';
// import 'services/practice_mode_service.dart';
// import 'services/tournament_service.dart';
// import 'services/spectator_service.dart';
// import 'services/ai/ai_router.dart';
// import 'services/ai/openai_backend.dart';
// import 'services/ai/gemini_backend.dart';
// import 'services/ai/claude_backend.dart';
// import 'config/environment_config.dart';
import 'utils/error_handler.dart';
import 'widgets/loading/app_loading_screen.dart';
import 'widgets/error/error_boundary.dart';
import 'widgets/navigation/main_navigation_wrapper.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/email_verification_screen.dart';
import 'widgets/notifications/in_app_notification_overlay.dart';
import 'utils/duplicate_course_cleanup.dart';

/// Main Flaire AI Study Platform App
class FlaireApp extends StatelessWidget {
  const FlaireApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: OptimizedProviders.createProviders(),

      // 🎯 ONE-SHOT LANGUAGE CHANGE MECHANISM:
      // Consumer2 listens to both ThemeProvider and LanguageProvider changes
      // When languageProvider.changeLanguage() is called anywhere in the app:
      // 1. LanguageProvider updates _currentLocale
      // 2. LanguageProvider calls notifyListeners()
      // 3. Consumer2 detects the change and rebuilds MaterialApp
      // 4. MaterialApp's locale property updates with new languageProvider.currentLocale
      // 5. ALL screens automatically get new AppLocalizations context
      // 6. UI updates instantly without app restart!
      child: Consumer2<ThemeProvider, LanguageProvider>(
        builder: (context, themeProvider, languageProvider, child) {
          // Set navigator key for in-app notifications
          InAppNotificationOverlay.setNavigatorKey(globalNavigatorKey);

          return MaterialApp(
            navigatorKey: globalNavigatorKey,
            title: 'Flaire - AI Study Platform',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,

            // 🌐 Dynamic locale that updates when languageProvider changes
            // This is the KEY to instant language switching!
            locale: languageProvider.currentLocale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],

            onGenerateRoute: AppRouter.generateRoute,
            builder: (context, child) {
              return ErrorBoundary(
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const AppInitializer(),
          );
        },
      ),
    );
  }
}

/// App Initializer - Handles app startup and routing
class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _isInitialized = false;
  bool _hasError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // Initialize services
      await _initializeServices();

      // Initialize providers
      await _initializeProviders();

      setState(() {
        _isInitialized = true;
      });
    } catch (e, stack) {
      GlobalErrorHandler.handleErrorStatic(e, stack);

      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _initializeServices() async {
    // Initialize Service Registry
    await ServiceRegistry().initialize();

    // Preload critical services
    await ServiceRegistry().preloadCriticalServices();

    // Initialize performance service
    final performanceService = ServiceRegistry().get<PerformanceService>();
    await performanceService.initialize();

    // Initialize other services lazily as needed
    if (!mounted) return;
    final soundService = ServiceRegistry().get<SoundService>();
    await soundService.initialize();

    if (!mounted) return;
    final accessibilityService = ServiceRegistry().get<AccessibilityService>();
    await accessibilityService.initialize();

    if (!mounted) return;
    final multilingualService = ServiceRegistry().get<MultilingualService>();
    await multilingualService.initialize();

    if (!mounted) return;
    final offlineModeService = ServiceRegistry().get<OfflineModeService>();
    await offlineModeService.initialize();

    if (!mounted) return;
    final mobileFirstService = ServiceRegistry().get<MobileFirstService>();
    await mobileFirstService.initialize();

    // Initialize Background Service Manager (all 13 background services)
    if (!mounted) return;
    Logger.info('🚀 Initializing Background Service Manager...');
    await BackgroundServiceManager().initialize();

    // Initialize RAG Flashcard Service for NotebookLM-style semantic retrieval
    if (!mounted) return;
    Logger.info('🧠 Initializing RAG Flashcard Service...');
    try {
      final geminiKey = AIConfig.geminiAPIKey;
      await RAGFlashcardService().initialize(geminiApiKey: geminiKey);
      Logger.info('✅ RAG Flashcard Service initialized');
    } catch (e) {
      Logger.warning('⚠️ RAG Service initialization failed (non-blocking): $e');
    }
  }

  Future<void> _initializeProviders() async {
    // Initialize theme provider first
    if (!mounted) return;
    final themeProvider = context.read<ThemeProvider>();
    await themeProvider.initialize();

    // Initialize language provider
    if (!mounted) return;
    final languageProvider = context.read<LanguageProvider>();
    await languageProvider.initialize();

    if (!mounted) return;
    final authProvider = context.read<AuthProvider>();
    await authProvider.initialize();

    // NotificationProvider will be initialized when notification system is added
    // Current focus is on core learning features (study, flashcards, battles, social)
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return AppLoadingScreen(
        message: 'Failed to initialize app: $_errorMessage',
        onRetry: () {
          setState(() {
            _hasError = false;
            _errorMessage = null;
            _isInitialized = false;
          });
          _initializeApp();
        },
      );
    }

    if (!_isInitialized) {
      return const AppLoadingScreen(
        message: 'Initializing Flaire...',
      );
    }

    return const AppNavigator();
  }
}

/// App Navigator - Handles navigation based on auth state and session
class AppNavigator extends StatefulWidget {
  const AppNavigator({super.key});

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<AppNavigator> {
  bool _userProvidersInitialized = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        // Show loading while checking auth state
        if (authProvider.isLoading) {
          return const AppLoadingScreen(
            message: 'Checking authentication...',
          );
        }

        // Show login screen if not authenticated
        if (!authProvider.isAuthenticated) {
          // Reset initialization flag when user logs out
          _userProvidersInitialized = false;
          // Clear user ID from background services on logout
          BackgroundServiceManager().clearUserId();
          // 🔔 Stop notification listener on logout
          UserNotificationListener.instance.stopListening();
          return const LoginScreen();
        }

        // Initialize user-dependent providers once authenticated
        // Use addPostFrameCallback to avoid setState during build
        if (!_userProvidersInitialized && authProvider.user != null) {
          _userProvidersInitialized = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _initializeUserProviders(context, authProvider.user!.id);
          });
        }

        // 🔐 SECURITY: Check email verification status
        // Users must verify email before accessing the app
        if (!authProvider.isEmailVerified) {
          return const EmailVerificationScreen();
        }

        // 🎯 SMART SESSION ROUTING with UserSessionService
        // This provides intelligent routing based on user state
        return FutureBuilder<bool>(
          future: _checkOnboardingStatus(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const AppLoadingScreen(
                message: 'Loading your profile...',
              );
            }

            final needsOnboarding = snapshot.data ?? false;

            // Show onboarding ONLY on first login after signup
            // All subsequent logins go directly to dashboard
            if (needsOnboarding) {
              return const OnboardingScreen();
            }

            // 🏠 DEFAULT: Always return to dashboard for returning users
            // This ensures:
            // - App closure + reopening → Dashboard (session persists)
            // - Background + foreground → Same screen (state preserved)
            // - Logout required to see login screen again
            // - Onboarding only shown once after signup
            return const MainNavigationWrapper();
          },
        );
      },
    );
  }

  /// Initialize providers that depend on the user ID
  void _initializeUserProviders(BuildContext context, String userId) {
    try {
      // Initialize GamificationProvider with userId to set up event listeners
      final gamificationProvider = context.read<GamificationProvider>();
      gamificationProvider.loadUserProgress(userId);

      // Set user ID in BackgroundServiceManager for personalized background tasks
      BackgroundServiceManager().setUserId(userId);

      // 🔔 Start listening for admin notifications with sound
      UserNotificationListener.instance.startListening(userId);

      // 🧹 Run duplicate course cleanup on app start
      _runDuplicateCourseCleanup(userId);

      Logger.info('User providers initialized for user: $userId');
    } catch (e) {
      Logger.error('Failed to initialize user providers: $e');
    }
  }

  /// Run duplicate course cleanup on app start
  Future<void> _runDuplicateCourseCleanup(String userId) async {
    try {
      final duplicateCount =
          await DuplicateCourseCleanup.countDuplicateMyDocuments(userId);

      if (duplicateCount > 1) {
        debugPrint(
            '🚨 Found $duplicateCount duplicate courses - cleaning up...');

        await DuplicateCourseCleanup.cleanupDuplicateMyDocuments(
          userId: userId,
        );

        await DuplicateCourseCleanup.cleanupEmptyCourses(
          userId: userId,
        );

        debugPrint('✅ Duplicate course cleanup complete');
      }
    } catch (e) {
      debugPrint('Error during duplicate cleanup: $e');
      // Don't block app startup if cleanup fails
    }
  }

  /// Check if user needs onboarding
  /// Returns true ONLY if this is first login AND onboarding not completed
  Future<bool> _checkOnboardingStatus() async {
    final sessionService = UserSessionService();

    // Check if user has completed onboarding
    final hasCompleted = await sessionService.hasCompletedOnboarding();

    // If already completed, never show onboarding again
    if (hasCompleted) {
      return false;
    }

    // Only show onboarding on first time login
    final isFirstTime = await sessionService.isFirstTimeLogin();
    return isFirstTime;
  }
}
