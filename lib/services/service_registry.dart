import '../config/ai_config.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import 'cache_service.dart';
import 'user_preferences_service.dart';
import 'gemini_service.dart';
import 'batch_diagram_generator_service.dart';
import 'exam_generation_service.dart';
import 'ai_service.dart';
import 'adaptive_learning_service.dart';
import 'diagram_type_service.dart';
import 'progressive_loading_service.dart';
import 'diagram_quality_service.dart';
import 'diagram_feedback_service.dart';
import 'diagram_accessibility_service.dart';
import 'learning_profile_service.dart';
import 'adaptive_difficulty_engine.dart';
import 'spaced_repetition_service.dart';
import 'study_scheduler_service.dart';
import 'review_prefetch_service.dart';
import 'ai/claude_service.dart';
import 'ai/cached_claude_service.dart';
// Sprint 10.6: UI Polish, Offline, Performance
import 'haptic_feedback_service.dart';
import 'offline_conflict_resolver.dart';
import 'performance_service.dart';
import '../utils/memory_optimizer.dart';
import '../utils/lazy_loader.dart';

/// Central service registry for dependency injection
/// All services are singletons and properly initialized here
///
/// Usage:
/// ```dart
/// // In main.dart or app initialization
/// await ServiceRegistry().initialize(userId: currentUser.id);
///
/// // Access services anywhere
/// final batchGen = ServiceRegistry().batchDiagramGeneratorService;
/// final result = await batchGen.preGenerateCourse(...);
/// ```
class ServiceRegistry {
  static final ServiceRegistry _instance = ServiceRegistry._internal();
  factory ServiceRegistry() => _instance;
  ServiceRegistry._internal();

  // Core services (singletons)
  late final CacheService cacheService;
  late final UserPreferencesService userPreferencesService;
  late final GeminiService geminiService;
  late final ClaudeService claudeService;
  late final CachedClaudeService cachedClaudeService;
  late final DiagramTypeService diagramTypeService;
  late final ProgressiveLoadingService progressiveLoadingService;
  late final DiagramQualityService diagramQualityService;
  late final DiagramFeedbackService diagramFeedbackService;
  late final DiagramAccessibilityService diagramAccessibilityService;
  late final LearningProfileService learningProfileService;
  late final AdaptiveDifficultyEngine adaptiveDifficultyEngine;

  // Phase 3 Enhancement #9: Spaced Repetition & Smart Review
  late final SpacedRepetitionService spacedRepetitionService;
  late final StudySchedulerService studySchedulerService;
  late final ReviewPrefetchService reviewPrefetchService;

  // Sprint 10.6: UI Polish, Offline Mode, Performance
  late final HapticFeedbackService hapticFeedbackService;
  late final OfflineConflictResolver offlineConflictResolver;
  late final PerformanceService performanceService;
  late final MemoryOptimizer memoryOptimizer;
  late final DataPreloader dataPreloader;

  // Feature services (initialized with dependencies)
  late final BatchDiagramGeneratorService batchDiagramGeneratorService;
  late final ExamGenerationService examGenerationService;
  late final AIService aiService;
  late final AdaptiveLearningService adaptiveLearningService;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  /// Initialize all services with proper dependency injection
  ///
  /// Must be called during app initialization with a valid userId
  /// Call this after Firebase authentication is complete
  Future<void> initialize({required String userId}) async {
    if (_initialized) return;

    // 1. Initialize core services (no dependencies)
    cacheService = CacheService();
    await cacheService.initialize();

    userPreferencesService = UserPreferencesService();
    await userPreferencesService.initialize(userId);

    geminiService = GeminiService();
    claudeService = ClaudeService();
    cachedClaudeService = CachedClaudeService(claudeService: claudeService);
    diagramTypeService = DiagramTypeService();
    progressiveLoadingService = ProgressiveLoadingService();
    await progressiveLoadingService.initialize();
    diagramQualityService = DiagramQualityService();
    await diagramQualityService.initialize();
    diagramFeedbackService = DiagramFeedbackService();
    await diagramFeedbackService.initialize();

    // Open Hive box for accessibility cache
    Box<dynamic>? accessibilityBox;
    try {
      accessibilityBox = await Hive.openBox('diagram_accessibility');
    } catch (e) {
      // Box may already be open, or error - continue without cache
      accessibilityBox = null;
    }

    diagramAccessibilityService = DiagramAccessibilityService(
      firestore: FirebaseFirestore.instance,
      cache: accessibilityBox,
      geminiApiKey: AIConfig.geminiAPIKey,
    );

    // Enhancement #8: Learning profile and adaptive difficulty
    learningProfileService = LearningProfileService();
    adaptiveDifficultyEngine = AdaptiveDifficultyEngine(
      profileService: learningProfileService,
    );

    // Enhancement #9: Spaced repetition and smart review
    spacedRepetitionService = SpacedRepetitionService(
      firestore: FirebaseFirestore.instance,
    );
    studySchedulerService = StudySchedulerService();
    reviewPrefetchService = ReviewPrefetchService(
      firestore: FirebaseFirestore.instance,
      spacedRepetitionService: spacedRepetitionService,
      studySchedulerService: studySchedulerService,
      cacheService: cacheService,
    );

    // Sprint 10.6: UI Polish, Offline Mode, Performance services
    hapticFeedbackService = HapticFeedbackService();
    offlineConflictResolver = OfflineConflictResolver();
    performanceService = PerformanceService();
    await performanceService.initialize();
    memoryOptimizer = MemoryOptimizer();
    memoryOptimizer.configureImageCache();
    memoryOptimizer.startMonitoring();
    dataPreloader = DataPreloader();

    // 2. Initialize feature services (with dependencies)
    batchDiagramGeneratorService = BatchDiagramGeneratorService(
      cacheService: cacheService,
      geminiService: geminiService,
      userPreferencesService: userPreferencesService,
      diagramTypeService: diagramTypeService,
    );

    examGenerationService = ExamGenerationService(
      geminiService: geminiService,
      claudeService: claudeService,
      cacheService: cacheService,
      preferencesService: userPreferencesService,
    );

    aiService = AIService();

    adaptiveLearningService = AdaptiveLearningService(
      apiKey: AIConfig.geminiAPIKey,
    );

    // 3. Start background services
    reviewPrefetchService.startBackgroundPrefetch();

    _initialized = true;
  }

  /// Dispose all services
  void dispose() {
    batchDiagramGeneratorService.dispose();
    progressiveLoadingService.dispose();
    diagramQualityService.dispose();
    diagramFeedbackService.dispose();
    diagramAccessibilityService.dispose();
    learningProfileService.dispose();
    studySchedulerService.dispose();
    reviewPrefetchService.dispose();
    cachedClaudeService.dispose();
    // Sprint 10.6 services disposal
    offlineConflictResolver.dispose();
    memoryOptimizer.dispose();
    // adaptiveDifficultyEngine has no dispose method
    // spacedRepetitionService has no dispose method
    // Add other disposals if needed
    _initialized = false;
  }

  /// Reset initialization state (useful for testing or logout)
  void reset() {
    dispose();
  }
}
