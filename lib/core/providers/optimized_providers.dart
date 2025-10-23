import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import '../services/service_registry.dart';
import 'lazy_provider.dart';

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
import '../../providers/social_provider.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/achievement_provider.dart';
import '../../providers/ai_tutor_provider.dart';
import '../../providers/study_rooms_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/document_provider.dart';
import '../../providers/timetable_provider.dart';

// Service imports
import '../../services/database_service.dart';
import '../../services/auth_service.dart';
import '../../services/chatgpt_service.dart';
import '../../services/chatgpt_service_v2.dart';
import '../../services/pdf_processing_service.dart';
import '../../services/integration_service.dart';
import '../../services/ai_service.dart';
import '../../services/advanced_ai_service.dart';
import '../../services/ai/ai_router.dart';
// Additional services deferred for future implementation:
// - sound_service.dart (Audio feedback system)
// - accessibility_service.dart (Screen reader support)
// - multilingual_service.dart (Multi-language support)
// - offline_mode_service.dart (Offline sync capabilities)
// - mobile_first_service.dart (Mobile optimizations)
// - performance_service.dart (Performance monitoring)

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
      // Authentication & User Management
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => UserProvider()),

      // Theme & UI
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ChangeNotifierProvider(
        create: (_) => GradientThemeProvider()..initializeTimeBasedGradients(),
      ),

      // Core Services (Non-lazy for immediate access)
      Provider<DatabaseService>(
          create: (_) => ServiceRegistry().get<DatabaseService>()),
      Provider<AuthService>(
          create: (_) => ServiceRegistry().get<AuthService>()),
      Provider<ChatGPTServiceV2>(
        create: (_) => ServiceRegistry().get<ChatGPTServiceV2>(),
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
      LazyChangeNotifierProvider<StudyProvider>(
        factory: (_) => StudyProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
      ),
      LazyChangeNotifierProvider<FlashcardsProvider>(
        factory: (_) => FlashcardsProvider(),
      ),
      LazyChangeNotifierProvider<ExamProvider>(
        factory: (_) => ExamProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
      ),
      LazyChangeNotifierProvider<ReviewProvider>(
        factory: (_) => ReviewProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
      ),

      // Battle System
      LazyChangeNotifierProvider<BattleProvider>(
        factory: (_) => BattleProvider(),
      ),
      LazyChangeNotifierProvider<EnhancedBattleProvider>(
        factory: (_) => EnhancedBattleProvider(),
      ),

      // Social Features
      LazyChangeNotifierProvider<AdvancedGroupProvider>(
        factory: (_) => AdvancedGroupProvider(),
      ),
      LazyChangeNotifierProvider<SocialProvider>(
        factory: (_) => SocialProvider(),
      ),

      // Analytics & Performance
      LazyChangeNotifierProvider<AnalyticsProvider>(
        factory: (_) => AnalyticsProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
      ),
      LazyChangeNotifierProvider<AchievementProvider>(
        factory: (_) => AchievementProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
      ),

      // Study Rooms
      LazyChangeNotifierProvider<StudyRoomsProvider>(
        factory: (_) => StudyRoomsProvider(),
      ),
    ];
  }

  /// AI providers with lazy loading
  static List<SingleChildWidget> _createAIProviders() {
    return [
      LazyProvider<AIService>(
          factory: (_) => ServiceRegistry().get<AIService>()),
      LazyProvider<AdvancedAIService>(
        factory: (_) => ServiceRegistry().get<AdvancedAIService>(),
      ),
      LazyProvider<AIRouter>(
        factory: (_) => ServiceRegistry().get<AIRouter>(),
      ),
      LazyChangeNotifierProvider<AITutorProvider>(
        factory: (_) => AITutorProvider(
          chatGPTService: ServiceRegistry().get<ChatGPTService>(),
        ),
        dependencies: const [ChatGPTService],
      ),
    ];
  }

  /// Integration providers with lazy loading
  static List<SingleChildWidget> _createIntegrationProviders() {
    return [
      // Integration service providers will be added in future phases:
      // - SoundService, AccessibilityService, MultilingualService
      // - OfflineModeService, MobileFirstService, PerformanceService
      // Current focus: core learning features (study, battles, social)
    ];
  }

  /// UI providers with lazy loading
  static List<SingleChildWidget> _createUIProviders() {
    return [
      LazyChangeNotifierProvider<NotificationProvider>(
        factory: (_) => NotificationProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
      ),
      LazyChangeNotifierProvider<ChatProvider>(
        factory: (_) => ChatProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
      ),
      LazyChangeNotifierProvider<DocumentProvider>(
        factory: (_) => DocumentProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
      ),
      LazyChangeNotifierProvider<TimetableProvider>(
        factory: (_) => TimetableProvider(
          integrationService: ServiceRegistry().get<IntegrationService>(),
        ),
        dependencies: const [IntegrationService],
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
          LazyChangeNotifierProvider<StudyProvider>(
            factory: (_) => StudyProvider(
              integrationService: ServiceRegistry().get<IntegrationService>(),
            ),
          ),
          LazyChangeNotifierProvider<FlashcardsProvider>(
            factory: (_) => FlashcardsProvider(),
          ),
        ];
      case 'battle':
        return [
          LazyChangeNotifierProvider<BattleProvider>(
            factory: (_) => BattleProvider(),
          ),
          LazyChangeNotifierProvider<EnhancedBattleProvider>(
            factory: (_) => EnhancedBattleProvider(),
          ),
        ];
      case 'ai':
        return _createAIProviders();
      case 'social':
        return [
          LazyChangeNotifierProvider<AdvancedGroupProvider>(
            factory: (_) => AdvancedGroupProvider(),
          ),
          LazyChangeNotifierProvider<SocialProvider>(
            factory: (_) => SocialProvider(),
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
