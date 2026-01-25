import 'package:flutter/foundation.dart';

// Import existing services
import '../../config/environment_config.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/integration_service.dart';
import '../../services/chatgpt_service_v2.dart';
import '../../services/pdf_processing_service.dart';
import '../../services/study_service.dart';
import '../../services/exam_service.dart';
import '../../services/flashcards_service.dart';
import '../../services/battle_service.dart';
import '../../services/enhanced_battle_service.dart';
import '../../services/tournament_service.dart';
import '../../services/group_service.dart';
import '../../services/social_service_firestore.dart';
import '../../services/analytics_service.dart';
import '../../services/performance_service.dart';
import '../../services/ai_service.dart';
import '../../services/advanced_ai_service.dart';
import '../../services/ai/ai_router.dart';
import '../../services/ai/ai_backend.dart';
import '../../services/ai/openai_backend.dart';
import '../../services/ai/gemini_backend.dart';
import '../../services/ai/claude_backend.dart';
import '../../services/ai/claude_service.dart';
import '../../services/gemini_service.dart';
import '../../services/sound_service.dart';
import '../../services/accessibility_service.dart';
import '../../services/multilingual_service.dart';
import '../../services/offline_mode_service.dart';
import '../../services/mobile_first_service.dart';
import '../../services/notifications/notification_service.dart'
    as notifications;
import '../../services/ai_translation_service.dart';
import '../../services/ai_timetable_service.dart';
import '../../services/document_service.dart';
import '../../services/chatgpt_service.dart';
// Sprint 10.6: UI Polish, Offline, Performance
import '../../services/haptic_feedback_service.dart';
import '../../services/offline_conflict_resolver.dart';
import '../../utils/memory_optimizer.dart';
import '../../utils/lazy_loader.dart';

// A+ Grade: Advanced Study System Services
import '../../services/irt_adaptive_testing_service.dart';
import '../../services/cat_engine_service.dart';
import '../../services/knowledge_graph_service.dart';
import '../../services/flashcard_import_export_service.dart';
import '../../services/spaced_repetition_service.dart';

/// Service Registry for centralized service management and discovery
/// Provides lazy loading, dependency injection, and service organization
class ServiceRegistry {
  static final ServiceRegistry _instance = ServiceRegistry._internal();
  factory ServiceRegistry() => _instance;
  ServiceRegistry._internal();

  final Map<Type, dynamic> _services = {};
  final Map<Type, ServiceFactory> _factories = {};
  final Map<Type, List<Type>> _dependencies = {};
  bool _initialized = false;

  /// Initialize the service registry with all services
  Future<void> initialize() async {
    if (_initialized) return;

    _registerCoreServices();
    _registerFeatureServices();
    _registerAIServices();
    _registerIntegrationServices();

    _initialized = true;
    debugPrint(
        'ServiceRegistry: Initialized with ${_services.length} services');
  }

  /// Register a service with its factory and dependencies
  void register<T>({
    required ServiceFactory<T> factory,
    List<Type> dependencies = const [],
    bool lazy = true,
  }) {
    _factories[T] = factory;
    _dependencies[T] = dependencies;

    if (!lazy) {
      _services[T] = _createService<T>();
    }

    debugPrint('ServiceRegistry: Registered ${T.toString()} (lazy: $lazy)');
  }

  /// Get a service instance (lazy loading)
  T get<T>() {
    if (!_services.containsKey(T)) {
      _services[T] = _createService<T>();
      debugPrint('ServiceRegistry: Created ${T.toString()}');
    }
    return _services[T] as T;
  }

  /// Check if a service is registered
  bool isRegistered<T>() => _factories.containsKey(T);

  /// Check if the service registry is initialized
  bool get isInitialized => _initialized;

  /// Get all registered service types
  List<Type> get registeredServices => _factories.keys.toList();

  /// Get service dependencies
  List<Type> getDependencies<T>() => _dependencies[T] ?? [];

  /// Create service instance with dependency injection
  T _createService<T>() {
    final factory = _factories[T];
    if (factory == null) {
      throw ServiceNotRegisteredException(T);
    }

    final dependencies = _dependencies[T] ?? [];
    final resolvedDependencies =
        dependencies.map((dep) => _getByType(dep)).toList();

    return factory(resolvedDependencies);
  }

  /// Helper method to get service by Type (not generic)
  dynamic _getByType(Type type) {
    return _getByTypeInternal(type, <Type>[]);
  }

  dynamic _getByTypeInternal(Type type, List<Type> resolvingStack) {
    if (_services.containsKey(type)) {
      return _services[type];
    }

    if (!_factories.containsKey(type)) {
      throw ServiceNotRegisteredException(type);
    }

    // Cycle detection: if we're already resolving this type, we have a circular
    // dependency in the graph.
    if (resolvingStack.contains(type)) {
      final chain =
          [...resolvingStack, type].map((t) => t.toString()).join(' -> ');
      throw Exception('Circular dependency detected: $chain');
    }

    final factory = _factories[type];
    if (factory == null) {
      throw ServiceNotRegisteredException(type);
    }

    final nextStack = [...resolvingStack, type];
    final dependencies = _dependencies[type] ?? [];
    final resolvedDependencies =
        dependencies.map((dep) => _getByTypeInternal(dep, nextStack)).toList();

    final instance = factory(resolvedDependencies);
    _services[type] = instance;
    return instance;
  }

  /// Preload critical services for faster initial access
  Future<void> preloadCriticalServices() async {
    debugPrint('ServiceRegistry: Preloading critical services...');

    final criticalServices = <Type>[
      AuthService,
      DatabaseService,
      ChatGPTServiceV2,
    ];

    for (final serviceType in criticalServices) {
      try {
        // Preload based on type
        if (serviceType == AuthService) {
          get<AuthService>();
        } else if (serviceType == DatabaseService) {
          get<DatabaseService>();
        } else if (serviceType == ChatGPTServiceV2) {
          get<ChatGPTServiceV2>();
        }
        debugPrint('ServiceRegistry: Preloaded $serviceType');
      } catch (e) {
        debugPrint('ServiceRegistry: Failed to preload $serviceType: $e');
      }
    }

    debugPrint('ServiceRegistry: Critical services preloaded');
  }

  /// Register core services
  void _registerCoreServices() {
    // Authentication & User Management
    register<AuthService>(
      factory: (_) => AuthService(),
      // IMPORTANT:
      // - `AuthService` touches Firebase (`FirebaseAuth.instance`) during
      //   construction.
      // - Eager construction makes tests (and any environment without Firebase
      //   initialization) fail at registry init time.
      // Keep it lazy and let the app initializer decide when to prewarm.
      lazy: true,
    );

    register<DatabaseService>(
      factory: (_) => DatabaseService(),
      // `DatabaseService` uses Firestore; keep lazy to avoid hard Firebase
      // dependency during basic DI setup (tests, tooling, etc.).
      lazy: true,
    );

    register<PDFProcessingService>(
      factory: (_) => PDFProcessingService(),
    );

    register<IntegrationService>(
      factory: (_) => IntegrationService(
        chatGPTService: get<ChatGPTServiceV2>(),
        databaseService: get<DatabaseService>(),
        pdfService: get<PDFProcessingService>(),
        aiRouter: null, // AIRouter is lazy-loaded, pass null for now
      ),
      dependencies: [ChatGPTServiceV2, DatabaseService, PDFProcessingService],
    );

    debugPrint('ServiceRegistry: Core services registered');
  }

  /// Register feature services
  void _registerFeatureServices() {
    // Study & Learning
    register<StudyService>(
      factory: (_) => StudyService(
        integrationService: get<IntegrationService>(),
      ),
      dependencies: [IntegrationService],
    );

    register<ExamService>(
      factory: (_) => ExamService(),
    );

    register<FlashcardsService>(
      factory: (_) => FlashcardsService(),
    );

    // Battle System
    register<BattleService>(
      factory: (_) => BattleService(),
    );

    register<EnhancedBattleService>(
      factory: (_) => EnhancedBattleService(),
    );

    register<TournamentService>(
      factory: (_) => TournamentService(),
    );

    // Social Features
    register<GroupService>(
      factory: (_) => GroupService(),
    );

    register<SocialServiceFirestore>(
      factory: (_) => SocialServiceFirestore(),
    );

    // Analytics & Performance
    register<AnalyticsService>(
      factory: (_) => AnalyticsService(),
    );

    register<PerformanceService>(
      factory: (_) => PerformanceService(),
    );

    debugPrint('ServiceRegistry: Feature services registered');
  }

  /// Register AI services
  void _registerAIServices() {
    register<ChatGPTServiceV2>(
      factory: (_) => ChatGPTServiceV2(
        apiKey: EnvironmentConfig.openAIApiKey,
      ),
      // Can be used in environments without configured API keys; keep lazy.
      // Also avoids early dependency creation during tests/tooling.
      lazy: true,
    );

    register<AIService>(
      factory: (_) => AIService(),
    );

    register<AdvancedAIService>(
      factory: (_) => AdvancedAIService(),
    );

    register<GeminiService>(
      factory: (_) => GeminiService(),
      // This can touch env/config and is not needed for most tests.
      lazy: true,
    );

    // Register AI Timetable Service (Task 9)
    register<AITimetableService>(
      factory: (_) => AITimetableService(
        claudeService: ClaudeService(),
        documentService: DocumentService(
          chatGPTService: ChatGPTService(
            apiKey: EnvironmentConfig.openAIApiKey,
          ),
        ),
      ),
      lazy: true,
    );

    register<AIRouter>(
      factory: (_) => _createAIRouter(),
    );

    debugPrint('ServiceRegistry: AI services registered');
  }

  /// Register integration services
  void _registerIntegrationServices() {
    register<SoundService>(
      factory: (_) => SoundService(),
    );

    register<AccessibilityService>(
      factory: (_) => AccessibilityService(),
    );

    register<MultilingualService>(
      factory: (_) => MultilingualService(),
    );

    register<OfflineModeService>(
      factory: (_) => OfflineModeService(),
    );

    register<MobileFirstService>(
      factory: (_) => MobileFirstService(),
    );

    register<AITranslationService>(
      factory: (_) => AITranslationService(),
    );

    // Sprint 10.6: UI Polish, Offline, Performance services
    register<HapticFeedbackService>(
      factory: (_) => HapticFeedbackService(),
    );

    register<OfflineConflictResolver>(
      factory: (_) => OfflineConflictResolver(),
    );

    register<MemoryOptimizer>(
      factory: (_) => MemoryOptimizer()..configureImageCache(),
    );

    register<DataPreloader>(
      factory: (_) => DataPreloader(),
    );

    // A+ Grade: Advanced Study System Services
    register<IRTAdaptiveTestingService>(
      factory: (_) => IRTAdaptiveTestingService(),
      lazy: true,
    );

    register<CATEngineService>(
      factory: (_) => CATEngineService(
        irtService: get<IRTAdaptiveTestingService>(),
      ),
      dependencies: [IRTAdaptiveTestingService],
      lazy: true,
    );

    register<KnowledgeGraphService>(
      factory: (_) => KnowledgeGraphService(),
      lazy: true,
    );

    register<FlashcardImportExportService>(
      factory: (_) => FlashcardImportExportService(),
      lazy: true,
    );

    register<SpacedRepetitionService>(
      factory: (_) => SpacedRepetitionService(),
      lazy: true,
    );

    debugPrint('ServiceRegistry: Integration services registered');
  }

  /// Create AI Router with available backends
  AIRouter _createAIRouter() {
    final backends = <AIBackend>[];

    // =========================================================================
    // AI BACKEND PRIORITY ORDER (Primary → Fallback)
    // =========================================================================
    // 1. CLAUDE SONNET 4.5 - Primary AI core (70% of requests)
    //    - Best for: reasoning, tutoring, creative writing, explanations
    //    - Cost: $3/1M input, $15/1M output tokens
    //
    // 2. GEMINI - Media generation (20% of requests)
    //    - Best for: image generation (Imagen 3), video (Veo 3), multimodal
    //    - Cost: ~$0.02/image, ~$0.05/video
    //
    // 3. OPENAI GPT-4 - Fallback (10% of requests)
    //    - Best for: quick factual queries, when Claude unavailable
    //    - Cost: $10/1M input, $30/1M output tokens
    // =========================================================================

    // 1. OpenAI GPT-4o backend (PRIMARY - ClaudeBackend uses OpenAI API)
    final claudeApiKey = EnvironmentConfig.openAIApiKey;
    if (claudeApiKey.isNotEmpty) {
      backends.add(ClaudeBackend(apiKey: claudeApiKey));
      debugPrint('✅ OpenAI GPT-4o initialized as PRIMARY AI core');
    } else {
      debugPrint(
          '⚠️ OpenAI API key not found - add OPENAI_API_KEY to .env.development');
    }

    // 2. Gemini backend (MEDIA - if API key available)
    final geminiApiKey = EnvironmentConfig.geminiApiKey;
    if (geminiApiKey.isNotEmpty) {
      backends.add(GeminiBackend(apiKey: geminiApiKey));
      debugPrint(
          '✅ Gemini initialized for media generation (Imagen 3 + Veo 3)');
    } else {
      debugPrint(
          '⚠️ Gemini API key not found - add GEMINI_API_KEY to .env.development');
    }

    // 3. OpenAI backend (FALLBACK - if API key available)
    final openAIKey = EnvironmentConfig.openAIApiKey;
    if (openAIKey.isNotEmpty) {
      backends.add(OpenAIBackend(get<ChatGPTServiceV2>()));
      debugPrint('✅ OpenAI GPT-4 initialized as FALLBACK');
    } else {
      debugPrint(
          '⚠️ OpenAI API key not found - add OPENAI_API_KEY to .env.development');
    }

    debugPrint('🎯 AI Router initialized with ${backends.length} backend(s)');
    return AIRouter(backends: backends);
  }

  /// Dispose all services
  void dispose() {
    for (final service in _services.values) {
      if (service is Disposable) {
        service.dispose();
      }
    }
    _services.clear();
    _factories.clear();
    _dependencies.clear();
    _initialized = false;
    debugPrint('ServiceRegistry: Disposed all services');
  }

  /// Send notification via NotificationService
  /// Note: NotificationService is initialized in main.dart before ServiceRegistry
  /// This static method provides convenient access from anywhere
  static Future<void> sendNotification({
    required String userId,
    required String title,
    required String body,
    required notifications.NotificationType type,
    Map<String, dynamic>? data,
    notifications.NotificationPriority priority =
        notifications.NotificationPriority.normal,
  }) async {
    return notifications.NotificationService.sendNotification(
      userId: userId,
      title: title,
      body: body,
      type: type,
      data: data,
      priority: priority,
    );
  }

  // ========================================
  // Compatibility Getters
  // These provide direct property access for services that are commonly used
  // ========================================

  /// CacheService for diagram caching - returns a stub if not registered
  dynamic get cacheService {
    try {
      return get<dynamic>();
    } catch (_) {
      return _CacheServiceStub();
    }
  }

  /// UserPreferencesService for user preferences
  dynamic get userPreferencesService {
    try {
      return get<dynamic>();
    } catch (_) {
      return _UserPreferencesServiceStub();
    }
  }

  /// DiagramQualityService for diagram quality analysis
  dynamic get diagramQualityService {
    try {
      return get<dynamic>();
    } catch (_) {
      return _DiagramServiceStub();
    }
  }

  /// DiagramFeedbackService for diagram feedback
  dynamic get diagramFeedbackService {
    try {
      return get<dynamic>();
    } catch (_) {
      return _DiagramServiceStub();
    }
  }

  /// DiagramAccessibilityService for diagram accessibility
  dynamic get diagramAccessibilityService {
    try {
      return get<dynamic>();
    } catch (_) {
      return _DiagramServiceStub();
    }
  }
}

// ========================================
// Stub classes for compatibility when services not registered
// ========================================

class _CacheServiceStub {
  Future<dynamic> getDiagramCacheStats() async => null;
  Future<void> cleanCache() async {}
  Future<void> clearAllCache() async {}
}

class _UserPreferencesServiceStub {
  Future<dynamic> getPreferences() async => null;
  Future<void> savePreferences(dynamic prefs) async {}
}

class _DiagramServiceStub {
  Future<dynamic> analyze(dynamic diagram) async => null;
  Future<void> provideFeedback(dynamic feedback) async {}
}

/// Service factory function type
typedef ServiceFactory<T> = T Function(List<dynamic> dependencies);

/// Exception thrown when a service is not registered
class ServiceNotRegisteredException implements Exception {
  final Type serviceType;
  ServiceNotRegisteredException(this.serviceType);

  @override
  String toString() =>
      'Service $serviceType is not registered in ServiceRegistry';
}

/// Interface for services that need cleanup
abstract class Disposable {
  void dispose();
}

/// Service categories for organization
enum ServiceCategory {
  core,
  feature,
  ai,
  integration,
  ui,
  analytics,
  social,
  battle,
  study,
  exam,
}

/// Service metadata for documentation and discovery
class ServiceMetadata {
  final String name;
  final String description;
  final ServiceCategory category;
  final List<String> dependencies;
  final bool isLazy;
  final bool isSingleton;

  const ServiceMetadata({
    required this.name,
    required this.description,
    required this.category,
    this.dependencies = const [],
    this.isLazy = true,
    this.isSingleton = true,
  });
}

/// Service discovery utility
class ServiceDiscovery {
  static final Map<Type, ServiceMetadata> _metadata = {};

  static void registerMetadata<T>(ServiceMetadata metadata) {
    _metadata[T] = metadata;
  }

  static ServiceMetadata? getMetadata<T>() => _metadata[T];

  static List<Type> getServicesByCategory(ServiceCategory category) {
    return _metadata.entries
        .where((entry) => entry.value.category == category)
        .map((entry) => entry.key)
        .toList();
  }

  static Map<ServiceCategory, List<Type>> getAllServicesByCategory() {
    final result = <ServiceCategory, List<Type>>{};
    for (final category in ServiceCategory.values) {
      result[category] = getServicesByCategory(category);
    }
    return result;
  }
}
