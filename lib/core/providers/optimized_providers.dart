import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import '../services/service_registry.dart';

// Provider imports
import '../../providers/auth_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../providers/study_provider.dart';
import '../../providers/flashcards_provider.dart';
import '../../providers/exam_provider.dart';
import '../../providers/review_provider.dart';
import '../../providers/battle_provider.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../providers/groups/advanced_group_provider.dart';
import '../../providers/group_chat_provider.dart';
import '../../providers/social_provider.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/achievement_provider.dart';
import '../../providers/ai_tutor_provider.dart';
import '../../providers/study_rooms_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/document_provider.dart';
import '../../providers/timetable_provider.dart';
import '../../providers/learning_paths_provider.dart';
import '../../providers/gamification_provider.dart';
import '../../providers/model_selection_provider.dart';
import '../../providers/super_admin_provider.dart'; // 🔐 Super Admin
import '../../providers/observer_mode_provider.dart'; // 👨‍👩‍👦 Observer Mode
import '../../providers/lesson_progress_provider.dart'; // 📊 Lesson Progress

// Service imports
import '../../services/database_service.dart';
import '../../services/auth_service.dart';
import '../../services/chatgpt_service.dart';
import '../../services/chatgpt_service_v2.dart';
import '../../services/gemini_service.dart';
import '../../config/environment_config.dart';
import '../../services/pdf_processing_service.dart';
import '../../services/integration_service.dart';
import '../../services/ai_service.dart';
import '../../services/advanced_ai_service.dart';
import '../../services/ai/ai_router.dart';
import '../../services/sound_service.dart';
import '../../services/accessibility_service.dart';
import '../../services/multilingual_service.dart';
import '../../services/offline_mode_service.dart';
import '../../services/mobile_first_service.dart';
import '../../services/performance_service.dart';
import '../../services/enhanced_gamification_service.dart';
import '../../services/audio_learning_service.dart';
import '../../services/enhanced_social_service.dart';
import '../../services/advanced_study_tools_service.dart';
import '../../services/journal_service.dart';
import '../../services/group_chat_service.dart';

// Sprint 10.6: UI Polish, Offline, Performance services
import '../../services/haptic_feedback_service.dart';
import '../../services/offline_conflict_resolver.dart';
import '../../utils/memory_optimizer.dart';

// Phase 7 & 8: Analytics Export & Insights services
import '../../services/analytics/marketplace_analytics_service.dart';
import '../../services/analytics/analytics_export_service.dart';
import '../../services/analytics/analytics_insights_service.dart';

// Social Sharing & Gamification services
import '../../services/social/social_sharing_service.dart';
import '../../services/gamification/gamification_service.dart';

/// Optimized provider setup with lazy loading and better organization
class OptimizedProviders {
  /// Create all providers with lazy loading and dependency injection
  static List<SingleChildWidget> createProviders() {
    return [
      // Core Providers (Initialize immediately)
      ..._createCoreProviders(),

      // Feature Providers (Lazy loaded)
      ..._createFeatureProviders(),

      // AI Providers (Lazy loaded)
      ..._createAIProviders(),

      // Integration Providers (Lazy loaded)
      ..._createIntegrationProviders(),

      // UI Providers (Lazy loaded)
      ..._createUIProviders(),
    ];
  }

  /// Core providers that need immediate initialization
  static List<SingleChildWidget> _createCoreProviders() {
    return [
      // Social Provider needs to be created first for AuthProvider
      ChangeNotifierProvider<SocialProvider>(
        create: (_) => SocialProvider(),
        lazy: false,
      ),
      
      // Authentication & User Management
      ChangeNotifierProxyProvider<SocialProvider, AuthProvider>(
        create: (context) => AuthProvider(
          socialProvider: context.read<SocialProvider>(),
        ),
        update: (context, socialProvider, previous) => previous ?? AuthProvider(
          socialProvider: socialProvider,
        ),
        lazy: false,
      ),
      ChangeNotifierProvider(create: (_) => UserProvider()),

      // 🔐 Super Admin (lazy - only needed for admin users)
      ChangeNotifierProvider(
        create: (_) => SuperAdminProvider(),
        lazy: true,
      ),

      // 👨‍👩‍👦 Observer Mode (lazy - only for parents/teachers)
      ChangeNotifierProvider(
        create: (_) => ObserverModeProvider(),
        lazy: true,
      ),

      // Theme & UI
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider(create: (_) => LanguageProvider()),
      // GradientThemeProvider syncs dark mode with ThemeProvider via ProxyProvider
      ChangeNotifierProxyProvider<ThemeProvider, GradientThemeProvider>(
        create: (_) => GradientThemeProvider()..initializeTimeBasedGradients(),
        update: (_, themeProvider, gradientProvider) {
          // Sync dark mode state from ThemeProvider
          final isDark = themeProvider.themeMode == ThemeMode.dark ||
              (themeProvider.themeMode == ThemeMode.system &&
                  themeProvider.isDarkMode);
          gradientProvider?.setDarkMode(isDark);
          return gradientProvider ?? GradientThemeProvider();
        },
      ),

      // Core Services (Non-lazy for immediate access)
      Provider<DatabaseService>(
          create: (_) => ServiceRegistry().get<DatabaseService>()),
      Provider<AuthService>(
          create: (_) => ServiceRegistry().get<AuthService>()),
      Provider<ChatGPTService>(
        create: (_) => ChatGPTService(apiKey: EnvironmentConfig.openAIApiKey),
      ),
      Provider<ChatGPTServiceV2>(
        create: (_) => ServiceRegistry().get<ChatGPTServiceV2>(),
      ),
      Provider<GeminiService>(
        create: (_) => ServiceRegistry().get<GeminiService>(),
      ),
      Provider<PDFProcessingService>(
        create: (_) => ServiceRegistry().get<PDFProcessingService>(),
      ),
      Provider<IntegrationService>(
        create: (_) => ServiceRegistry().get<IntegrationService>(),
      ),
    ];
  }

  /// Feature providers with lazy loading
  static List<SingleChildWidget> _createFeatureProviders() {
    return [
      // Study & Learning
      ChangeNotifierProvider<StudyProvider>(
        create: (_) => StudyProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),
      ChangeNotifierProvider<FlashcardsProvider>(
        create: (_) => FlashcardsProvider(),
        lazy: true,
      ),
      ChangeNotifierProvider<LessonProgressProvider>(
        create: (_) => LessonProgressProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),
      ChangeNotifierProvider<ExamProvider>(
        create: (_) => ExamProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),
      ChangeNotifierProvider<ReviewProvider>(
        create: (_) => ReviewProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),

      // Battle System
      ChangeNotifierProvider<BattleProvider>(
        create: (_) => BattleProvider(),
        lazy: true,
      ),
      ChangeNotifierProvider<EnhancedBattleProvider>(
        create: (_) => EnhancedBattleProvider(),
        lazy: true,
      ),

      // Social Features
      ChangeNotifierProvider<AdvancedGroupProvider>(
        create: (_) => AdvancedGroupProvider(),
        lazy: true,
      ),
      // Group Chat Service & Provider
      Provider<GroupChatService>(
        create: (_) => GroupChatService(),
        lazy: true,
      ),
      ChangeNotifierProvider<GroupChatProvider>(
        create: (context) => GroupChatProvider(
          groupChatService: context.read<GroupChatService>(),
        ),
        lazy: true,
      ),

      // Social Sharing Service
      Provider<SocialSharingService>(
        create: (_) => SocialSharingService(),
        lazy: true,
      ),

      // Analytics & Performance
      ChangeNotifierProvider<AnalyticsProvider>(
        create: (_) => AnalyticsProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),

      // Phase 7 & 8: Advanced Analytics Services
      Provider<MarketplaceAnalyticsService>(
        create: (_) => MarketplaceAnalyticsService(),
        lazy: true,
      ),
      Provider<AnalyticsExportService>(
        create: (context) => AnalyticsExportService(
          context.read<MarketplaceAnalyticsService>(),
        ),
        lazy: true,
      ),
      Provider<AnalyticsInsightsService>(
        create: (context) => AnalyticsInsightsService(
          context.read<MarketplaceAnalyticsService>(),
        ),
        lazy: true,
      ),

      ChangeNotifierProvider<AchievementProvider>(
        create: (_) => AchievementProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),

      // Study Rooms
      ChangeNotifierProvider<StudyRoomsProvider>(
        create: (_) => StudyRoomsProvider(),
        lazy: true,
      ),

      // Learning Paths
      ChangeNotifierProvider<LearningPathsProvider>(
        create: (_) => LearningPathsProvider(),
        lazy: true,
      ),

      // Gamification
      ChangeNotifierProvider<GamificationProvider>(
        create: (_) => GamificationProvider(),
        lazy: true,
      ),

      // Advanced Gamification Service (depends on SocialSharingService)
      ProxyProvider<SocialSharingService, GamificationService>(
        update: (_, socialService, __) => GamificationService(socialService),
        lazy: true,
      ),

      // Journal Service
      ChangeNotifierProvider<JournalService>(
        create: (_) => JournalService(),
        lazy: true,
      ),
    ];
  }

  /// AI providers with lazy loading
  static List<SingleChildWidget> _createAIProviders() {
    return [
      // Model Selection Provider (for AI model management)
      ChangeNotifierProvider<ModelSelectionProvider>(
        create: (_) => ModelSelectionProvider()..initialize(),
        lazy: false, // Initialize immediately for model selection
      ),
      Provider<AIService>(
        create: (_) => ServiceRegistry().get<AIService>(),
        lazy: true,
      ),
      // AdvancedAIService extends ChangeNotifier, so use ChangeNotifierProvider
      ChangeNotifierProvider<AdvancedAIService>(
        create: (_) => ServiceRegistry().get<AdvancedAIService>(),
        lazy: true,
      ),
      Provider<AIRouter>(
        create: (_) => ServiceRegistry().get<AIRouter>(),
        lazy: true,
      ),
      ChangeNotifierProvider<AITutorProvider>(
        create: (_) => AITutorProvider(
          geminiService: ServiceRegistry().get<GeminiService>(),
        ),
        lazy: true,
      ),
    ];
  }

  /// Integration providers with lazy loading
  static List<SingleChildWidget> _createIntegrationProviders() {
    return [
      // Mobile Service (extends ChangeNotifier)
      ChangeNotifierProvider<MobileFirstService>(
        create: (_) => MobileFirstService(),
        lazy: true,
      ),

      // Gamification Service (with ChangeNotifier)
      ChangeNotifierProvider<EnhancedGamificationService>(
        create: (_) => EnhancedGamificationService(),
        lazy: true,
      ),

      // Audio Learning Service (extends ChangeNotifier)
      ChangeNotifierProvider<AudioLearningService>(
        create: (_) => AudioLearningService(),
        lazy: true,
      ),

      // Enhanced Social Service (extends ChangeNotifier)
      ChangeNotifierProvider<EnhancedSocialService>(
        create: (_) => EnhancedSocialService(),
        lazy: true,
      ),

      // Other Services (no ChangeNotifier - use Provider)
      Provider<AccessibilityService>(
        create: (_) => ServiceRegistry().get<AccessibilityService>(),
        lazy: true,
      ),
      Provider<MultilingualService>(
        create: (_) => ServiceRegistry().get<MultilingualService>(),
        lazy: true,
      ),
      Provider<OfflineModeService>(
        create: (_) => ServiceRegistry().get<OfflineModeService>(),
        lazy: true,
      ),
      Provider<AdvancedStudyToolsService>(
        create: (_) => AdvancedStudyToolsService(),
        lazy: true,
      ),

      // Performance & Sound
      Provider<PerformanceService>(
        create: (_) => PerformanceService(),
        lazy: true,
      ),
      Provider<SoundService>(
        create: (_) => SoundService(),
        lazy: true,
      ),

      // Sprint 10.6: UI Polish, Offline, Performance
      Provider<HapticFeedbackService>(
        create: (_) => HapticFeedbackService(),
        lazy: true,
      ),
      ChangeNotifierProvider<OfflineConflictResolver>(
        create: (_) => OfflineConflictResolver(),
        lazy: true,
      ),
      Provider<MemoryOptimizer>(
        create: (_) => MemoryOptimizer()..configureImageCache(),
        lazy: true,
      ),
    ];
  }

  /// UI providers with lazy loading
  static List<SingleChildWidget> _createUIProviders() {
    return [
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),
      ChangeNotifierProvider<ChatProvider>(
        create: (_) => ChatProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),
      ChangeNotifierProvider<DocumentProvider>(
        create: (_) => DocumentProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),
      ChangeNotifierProvider<TimetableProvider>(
        create: (_) => TimetableProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        lazy: true,
      ),
    ];
  }

  /// Create providers by category for better organization
  static List<SingleChildWidget> createProvidersByCategory(
      ServiceCategory category) {
    switch (category) {
      case ServiceCategory.core:
        return _createCoreProviders();
      case ServiceCategory.feature:
        return _createFeatureProviders();
      case ServiceCategory.ai:
        return _createAIProviders();
      case ServiceCategory.integration:
        return _createIntegrationProviders();
      case ServiceCategory.ui:
        return _createUIProviders();
      default:
        return [];
    }
  }

  /// Create minimal providers for testing
  static List<SingleChildWidget> createTestProviders() {
    // Tests frequently construct providers without running the real app bootstrap.
    // Ensure the ServiceRegistry is initialized so Provider factories that call
    // ServiceRegistry().get<T>() don't crash with ServiceNotRegisteredException.
    //
    // Note: initialize() is idempotent; we intentionally don't await it here.
    // Tests that need strict ordering should await ServiceRegistry().initialize()
    // in setUpAll().
    // ignore: unawaited_futures
    ServiceRegistry().initialize();

    return [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => UserProvider()),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      Provider<DatabaseService>(
          create: (_) => ServiceRegistry().get<DatabaseService>()),
      Provider<IntegrationService>(
          create: (_) => ServiceRegistry().get<IntegrationService>()),
    ];
  }

  /// Create providers for specific features
  static List<SingleChildWidget> createFeatureProviders(String feature) {
    switch (feature.toLowerCase()) {
      case 'study':
        return [
          ChangeNotifierProvider<StudyProvider>(
            create: (_) => StudyProvider(
              integrationService: ServiceRegistry().get<IntegrationService>(),
            ),
            lazy: true,
          ),
          ChangeNotifierProvider<FlashcardsProvider>(
            create: (_) => FlashcardsProvider(),
            lazy: true,
          ),
        ];
      case 'battle':
        return [
          ChangeNotifierProvider<BattleProvider>(
            create: (_) => BattleProvider(),
            lazy: true,
          ),
          ChangeNotifierProvider<EnhancedBattleProvider>(
            create: (_) => EnhancedBattleProvider(),
            lazy: true,
          ),
        ];
      case 'ai':
        return _createAIProviders();
      case 'social':
        return [
          ChangeNotifierProvider<AdvancedGroupProvider>(
            create: (_) => AdvancedGroupProvider(),
            lazy: true,
          ),
          ChangeNotifierProvider<SocialProvider>(
            create: (_) => SocialProvider(),
            lazy: true,
          ),
        ];
      default:
        return [];
    }
  }
}

/// Provider initialization manager
class ProviderInitializationManager {
  static final Map<String, bool> _initializedFeatures = {};

  /// Initialize providers for a specific feature
  static Future<void> initializeFeature(String feature) async {
    if (_initializedFeatures[feature] == true) return;

    // Create providers for this feature
    OptimizedProviders.createFeatureProviders(feature);
    // Initialize providers here if needed

    _initializedFeatures[feature] = true;
    debugPrint('ProviderInitializationManager: Initialized $feature feature');
  }

  /// Check if feature is initialized
  static bool isFeatureInitialized(String feature) {
    return _initializedFeatures[feature] ?? false;
  }

  /// Get initialization status of all features
  static Map<String, bool> getInitializationStatus() {
    return Map.from(_initializedFeatures);
  }

  /// Reset initialization status
  static void reset() {
    _initializedFeatures.clear();
  }
}
