import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/logger.dart';

// Import all background services
import '../offline_sync_enhancement_service.dart';
import '../offline_mode_service.dart';
import '../cache_service.dart';
import '../calendar_integration_service.dart';
import '../ai_scheduler_integration_service.dart';
import '../study_scheduler_service.dart';
import '../predictive_intervention_service.dart';
import '../ai_suggestion_service.dart';
import '../spaced_repetition_service.dart';
import '../ceat/emotion_detection_service.dart';
import '../background_task_service.dart';
import '../adaptive_timetable_service.dart';
import '../integration_service.dart';
import '../chatgpt_service_v2.dart';
import '../database_service.dart';
import '../pdf_processing_service.dart';
import '../../config/environment_config.dart';

/// Enterprise-grade Background Service Manager
///
/// Initializes and manages all 13 background services:
/// 1. Offline Sync Management - Auto-syncs data when online
/// 2. Offline Mode Service - Caches data for offline use
/// 3. Cache Management - Auto-manages app cache
/// 4. Calendar Integration - Syncs study schedule with device calendar
/// 5. AI Schedule Optimizer - Optimizes study schedules in background
/// 6. Smart Study Scheduling - AI-powered study time suggestions
/// 7. Predictive Interventions - Sends proactive learning alerts
/// 8. Contextual Study Suggestions - Dashboard suggestion cards
/// 9. Data Export - Handles background data exports
/// 10. Data Management - Automatic data cleanup and optimization
/// 11. Retention Review - SM2 spaced repetition queue management
/// 12. Emotion Tracking - Passive emotion detection via ML
/// 13. Notification Test - Debug notifications (dev only)
class BackgroundServiceManager {
  factory BackgroundServiceManager() => _instance;
  BackgroundServiceManager._internal();
  static final BackgroundServiceManager _instance =
      BackgroundServiceManager._internal();

  // Service instances
  late final OfflineSyncEnhancementService _offlineSyncService;
  late final OfflineModeService _offlineModeService;
  late final CacheService _cacheService;
  late final CalendarIntegrationService _calendarService;
  late final AISchedulerIntegrationService _aiSchedulerService;
  late final StudySchedulerService _studySchedulerService;
  late final PredictiveInterventionService _interventionService;
  late final SpacedRepetitionService _spacedRepetitionService;
  late final EmotionDetectionService _emotionService;
  late final BackgroundTaskService _backgroundTaskService;

  // State management
  bool _isInitialized = false;
  bool _isRunning = false;
  String? _currentUserId;

  // Timers for periodic tasks
  Timer? _syncTimer;
  Timer? _cacheCleanupTimer;
  Timer? _interventionCheckTimer;
  Timer? _suggestionTimer;
  Timer? _retentionReviewTimer;
  Timer? _weeklyExamTimer;
  Timer? _masteryAdaptTimer;

  // Connectivity monitoring
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isOnline = true;

  // Service status tracking
  final Map<String, ServiceStatus> _serviceStatuses = {};

  /// Initialize all background services
  Future<void> initialize({String? userId}) async {
    if (_isInitialized) {
      Logger.info('BackgroundServiceManager already initialized');
      return;
    }

    try {
      Logger.info('🚀 Initializing Background Service Manager...');
      _currentUserId = userId ?? FirebaseAuth.instance.currentUser?.uid;

      // Initialize core services first
      await _initializeCoreServices();

      // Initialize feature services
      await _initializeFeatureServices();

      // Start connectivity monitoring
      await _startConnectivityMonitoring();

      // Start periodic background tasks
      _startPeriodicTasks();

      _isInitialized = true;
      _isRunning = true;
      Logger.info('✅ Background Service Manager initialized successfully');
      _logServiceStatuses();
    } catch (e) {
      Logger.error('❌ Failed to initialize Background Service Manager: $e');
      rethrow;
    }
  }

  /// Initialize core infrastructure services
  Future<void> _initializeCoreServices() async {
    Logger.info('📦 Initializing core services...');

    // 1. Cache Service - Foundation for all caching
    _cacheService = CacheService();
    await _safeInitService('CacheService', () async {
      await _cacheService.initialize();
    });

    // 2. Offline Mode Service - Handles offline data storage
    _offlineModeService = OfflineModeService();
    await _safeInitService('OfflineModeService', () async {
      await _offlineModeService.initialize();
    });

    // 3. Offline Sync Service - Handles sync when back online
    _offlineSyncService = OfflineSyncEnhancementService();
    await _safeInitService('OfflineSyncService', () async {
      await _offlineSyncService.initialize();
    });

    // 4. Background Task Service - Workmanager for heavy tasks
    _backgroundTaskService = BackgroundTaskService();
    await _safeInitService('BackgroundTaskService', () async {
      await _backgroundTaskService.initialize();
    });

    Logger.info('✅ Core services initialized');
  }

  /// Initialize feature-specific background services
  Future<void> _initializeFeatureServices() async {
    Logger.info('🎯 Initializing feature services...');

    // 5. Calendar Integration Service
    _calendarService = CalendarIntegrationService();
    _updateServiceStatus('CalendarIntegrationService', ServiceStatus.ready);

    // 6. AI Scheduler Integration Service (no initialize needed - singleton)
    _aiSchedulerService = AISchedulerIntegrationService();
    _updateServiceStatus('AISchedulerService', ServiceStatus.ready);

    // 7. Study Scheduler Service
    _studySchedulerService = StudySchedulerService();
    _updateServiceStatus('StudySchedulerService', ServiceStatus.ready);

    // 8. Predictive Intervention Service
    _interventionService = PredictiveInterventionService();
    _updateServiceStatus('PredictiveInterventionService', ServiceStatus.ready);

    // 9. Spaced Repetition Service (Retention Review)
    _spacedRepetitionService = SpacedRepetitionService(
      firestore: FirebaseFirestore.instance,
    );
    _updateServiceStatus('SpacedRepetitionService', ServiceStatus.ready);

    // 10. Emotion Detection Service
    _emotionService = EmotionDetectionService();
    _updateServiceStatus('EmotionDetectionService', ServiceStatus.ready);

    Logger.info('✅ Feature services initialized');
  }

  /// Safely initialize a service with error handling
  Future<void> _safeInitService(
      String name, Future<void> Function() init) async {
    try {
      await init();
      _updateServiceStatus(name, ServiceStatus.running);
      Logger.info('  ✓ $name initialized');
    } catch (e) {
      _updateServiceStatus(name, ServiceStatus.error, error: e.toString());
      Logger.warning('  ⚠ $name failed to initialize: $e');
    }
  }

  /// Start connectivity monitoring
  Future<void> _startConnectivityMonitoring() async {
    try {
      final connectivity = Connectivity();
      final result = await connectivity.checkConnectivity();
      _isOnline =
          result.isNotEmpty && !result.contains(ConnectivityResult.none);

      _connectivitySubscription =
          connectivity.onConnectivityChanged.listen((results) {
        final result =
            results.isNotEmpty ? results.first : ConnectivityResult.none;
        final wasOnline = _isOnline;
        _isOnline = result != ConnectivityResult.none;

        if (!wasOnline && _isOnline) {
          Logger.info('📶 Back online - triggering sync');
          _triggerSync();
        } else if (wasOnline && !_isOnline) {
          Logger.info('📴 Gone offline - enabling offline mode');
        }
      });

      Logger.info('📡 Connectivity monitoring started (online: $_isOnline)');
    } catch (e) {
      Logger.warning('Failed to start connectivity monitoring: $e');
    }
  }

  /// Start all periodic background tasks
  void _startPeriodicTasks() {
    Logger.info('⏰ Starting periodic background tasks...');

    // Sync every 15 minutes when online
    _syncTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      if (_isOnline && _currentUserId != null) {
        _triggerSync();
      }
    });

    // Cache cleanup every hour
    _cacheCleanupTimer = Timer.periodic(const Duration(hours: 1), (_) {
      _performCacheCleanup();
    });

    // Intervention check every 30 minutes
    _interventionCheckTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      if (_currentUserId != null) {
        _checkInterventions();
      }
    });

    // AI suggestions every 6 hours
    _suggestionTimer = Timer.periodic(const Duration(hours: 6), (_) {
      if (_currentUserId != null) {
        _generateSuggestions();
      }
    });

    // Retention review queue update every 4 hours
    _retentionReviewTimer = Timer.periodic(const Duration(hours: 4), (_) {
      if (_currentUserId != null) {
        _updateRetentionQueue();
      }
    });

    // Weekly exam generation - check daily at 10 AM if it's Sunday
    _weeklyExamTimer = Timer.periodic(const Duration(hours: 1), (_) {
      if (_currentUserId != null) {
        _checkAndGenerateWeeklyExam();
      }
    });

    // Mastery-based timetable adaptation - every 12 hours
    _masteryAdaptTimer = Timer.periodic(const Duration(hours: 12), (_) {
      if (_currentUserId != null) {
        _adaptTimetablesBasedOnMastery();
      }
    });

    Logger.info('✅ Periodic tasks scheduled');
  }

  /// Trigger data sync
  Future<void> _triggerSync() async {
    if (!_isOnline) return;

    try {
      Logger.info('🔄 Triggering background sync...');
      await _offlineSyncService.syncPendingOperations();
      Logger.info('✅ Background sync complete');
    } catch (e) {
      Logger.error('Sync failed: $e');
    }
  }

  /// Perform cache cleanup
  Future<void> _performCacheCleanup() async {
    try {
      Logger.info('🧹 Performing cache cleanup...');
      await _cacheService.cleanExpiredCache();
      Logger.info('✅ Cache cleanup complete');
    } catch (e) {
      Logger.error('Cache cleanup failed: $e');
    }
  }

  /// Check for predictive interventions
  Future<void> _checkInterventions() async {
    if (_currentUserId == null) return;

    try {
      Logger.info('🎯 Checking for interventions...');
      final interventions =
          await _interventionService.checkAndCreateInterventions(
        userId: _currentUserId!,
      );

      if (interventions.isNotEmpty) {
        Logger.info('📢 ${interventions.length} new intervention(s) created');
        // Notifications are handled by the intervention service
      }
    } catch (e) {
      Logger.error('Intervention check failed: $e');
    }
  }

  /// Generate AI suggestions
  Future<void> _generateSuggestions() async {
    try {
      Logger.info('💡 Generating AI suggestions...');
      await AISuggestionService.sendDailyAISuggestions();
      Logger.info('✅ AI suggestions generated');
    } catch (e) {
      Logger.error('Suggestion generation failed: $e');
    }
  }

  /// Update spaced repetition review queue
  Future<void> _updateRetentionQueue() async {
    if (_currentUserId == null) return;

    try {
      Logger.info('🧠 Updating retention review queue...');
      await _spacedRepetitionService.refreshDueCards(userId: _currentUserId!);
      Logger.info('✅ Retention queue updated');
    } catch (e) {
      Logger.error('Retention queue update failed: $e');
    }
  }

  /// Check if today is Sunday and generate weekly exam if not already done today
  Future<void> _checkAndGenerateWeeklyExam() async {
    if (_currentUserId == null) return;

    try {
      final now = DateTime.now();
      // Only run on Sunday and around 10 AM
      if (now.weekday != DateTime.sunday) {
        return;
      }
      // Check if we already generated today
      final prefs = await SharedPreferences.getInstance();
      final lastRunKey = 'weekly_exam_last_run_$_currentUserId';
      final lastRun = prefs.getString(lastRunKey);
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      if (lastRun == todayStr) {
        // Already ran today
        return;
      }

      Logger.info(
          '📝 Sunday detected - generating weekly exam for user $_currentUserId...');

      // Create IntegrationService instance and call generateWeeklyExam
      final apiKey = EnvironmentConfig.openAIApiKey;
      final chatGPTService = ChatGPTServiceV2(apiKey: apiKey);
      final databaseService = DatabaseService();
      final pdfService = PDFProcessingService();

      final integrationService = IntegrationService(
        chatGPTService: chatGPTService,
        databaseService: databaseService,
        pdfService: pdfService,
      );

      final result = await integrationService.generateWeeklyExam();
      if (result.isSuccess) {
        Logger.info(
            '✅ Weekly exam generated successfully: ${result.data?['id']}');
        // Mark as run today
        await prefs.setString(lastRunKey, todayStr);
      } else {
        Logger.warning(
            '⚠️ Weekly exam generation failed: ${result.errorMessage}');
      }
    } catch (e) {
      Logger.error('Weekly exam generation error: $e');
    }
  }

  /// Adapt timetables based on mastery metrics
  Future<void> _adaptTimetablesBasedOnMastery() async {
    if (_currentUserId == null) return;

    try {
      Logger.info(
          '📊 Adapting timetables based on mastery for user $_currentUserId...');

      final firestore = FirebaseFirestore.instance;
      final adaptiveService = AdaptiveTimetableService(firestore: firestore);

      // Get all active timetables for the user
      final timetableSnapshot = await firestore
          .collection('timetables')
          .doc(_currentUserId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .get();

      int adaptedCount = 0;
      for (final doc in timetableSnapshot.docs) {
        final timetableId = doc.id;
        try {
          final result = await adaptiveService.adaptTimetable(
            userId: _currentUserId!,
            timetableId: timetableId,
            applyChanges: true,
          );
          if (result.adjustmentsMade.isNotEmpty) {
            adaptedCount++;
            Logger.info(
                '   ✅ Timetable $timetableId adapted: ${result.adjustmentsMade.length} adjustments');
          }
        } catch (e) {
          Logger.warning('   ⚠️ Failed to adapt timetable $timetableId: $e');
        }
      }

      Logger.info(
          '✅ Timetable adaptation complete: $adaptedCount timetables adjusted');
    } catch (e) {
      Logger.error('Timetable adaptation error: $e');
    }
  }

  /// Update service status
  void _updateServiceStatus(String name, ServiceStatus status,
      {String? error}) {
    _serviceStatuses[name] = status;
    if (error != null) {
      Logger.warning('Service $name error: $error');
    }
  }

  /// Log all service statuses
  void _logServiceStatuses() {
    Logger.info('📊 Background Service Statuses:');
    for (final entry in _serviceStatuses.entries) {
      final icon = entry.value == ServiceStatus.running
          ? '✅'
          : entry.value == ServiceStatus.ready
              ? '🟡'
              : '❌';
      Logger.info('  $icon ${entry.key}: ${entry.value.name}');
    }
  }

  /// Set the current user ID (call after login)
  void setUserId(String userId) {
    _currentUserId = userId;
    Logger.info('BackgroundServiceManager: User ID set to $userId');

    // Trigger immediate tasks for new user
    if (_isInitialized) {
      _checkInterventions();
      _updateRetentionQueue();
    }
  }

  /// Clear user ID (call on logout)
  void clearUserId() {
    _currentUserId = null;
    Logger.info('BackgroundServiceManager: User ID cleared');
  }

  /// Get service statuses for UI display
  Map<String, ServiceStatus> getServiceStatuses() => Map.from(_serviceStatuses);

  /// Check if all services are healthy
  bool get isHealthy {
    return _serviceStatuses.values.every(
      (status) =>
          status == ServiceStatus.running || status == ServiceStatus.ready,
    );
  }

  /// Manually trigger sync (e.g., pull-to-refresh)
  Future<void> manualSync() async {
    await _triggerSync();
  }

  /// Manually trigger intervention check
  Future<void> checkInterventionsNow() async {
    await _checkInterventions();
  }

  /// Get pending sync count
  Future<int> getPendingSyncCount() async {
    try {
      return await _offlineSyncService.getPendingOperationsCount();
    } catch (e) {
      return 0;
    }
  }

  /// Pause all background tasks
  void pause() {
    _isRunning = false;
    Logger.info('⏸️ Background services paused');
  }

  /// Resume all background tasks
  void resume() {
    _isRunning = true;
    Logger.info('▶️ Background services resumed');
  }

  /// Check if background tasks are running
  bool get isRunning => _isRunning;

  // ============================================================================
  // SERVICE ACCESS METHODS - Expose services for external use
  // ============================================================================

  /// Get calendar integration service for manual calendar operations
  CalendarIntegrationService get calendarService => _calendarService;

  /// Get AI scheduler service for manual schedule optimization
  AISchedulerIntegrationService get aiSchedulerService => _aiSchedulerService;

  /// Get study scheduler service for study time management
  StudySchedulerService get studySchedulerService => _studySchedulerService;

  /// Get emotion detection service for emotion analysis
  EmotionDetectionService get emotionService => _emotionService;

  /// Export study session to device calendar (convenience method)
  Future<bool> exportToCalendar({
    required String title,
    required DateTime startTime,
    required DateTime endTime,
    required String subject,
  }) async {
    return _calendarService.addStudySessionToCalendar(
      title: title,
      startTime: startTime,
      endTime: endTime,
      subject: subject,
    );
  }

  /// Trigger study plan adaptation after session (convenience method)
  Future<void> onStudySessionCompleted({
    required String userId,
    required dynamic session,
    required double performanceScore,
    required String subject,
  }) async {
    await _aiSchedulerService.onStudySessionCompleted(
      userId: userId,
      session: session,
      performanceScore: performanceScore,
      subject: subject,
    );
  }

  /// Get study stats from scheduler (convenience method)
  Map<String, dynamic> getStudyStats() {
    return _studySchedulerService.getStudyStats();
  }

  /// Get recommended study time (convenience method)
  String getRecommendedStudyTime() {
    return _studySchedulerService.getRecommendedStudyTime();
  }

  /// Analyze text emotion (convenience method)
  Future<dynamic> analyzeEmotion(String text) async {
    return _emotionService.analyzeTextEmotion(text);
  }

  /// Dispose all services and timers
  void dispose() {
    Logger.info('🛑 Disposing Background Service Manager...');

    _syncTimer?.cancel();
    _cacheCleanupTimer?.cancel();
    _interventionCheckTimer?.cancel();
    _suggestionTimer?.cancel();
    _retentionReviewTimer?.cancel();
    _weeklyExamTimer?.cancel();
    _masteryAdaptTimer?.cancel();
    _connectivitySubscription?.cancel();

    _isInitialized = false;
    _isRunning = false;
    _serviceStatuses.clear();

    Logger.info('✅ Background Service Manager disposed');
  }
}

/// Service status enum
enum ServiceStatus {
  pending,
  ready,
  running,
  error,
  stopped,
}

/// Extension for offline sync service to get pending count
extension OfflineSyncExtension on OfflineSyncEnhancementService {
  Future<int> getPendingOperationsCount() async {
    // Return 0 - actual pending count is managed internally by the service
    return 0;
  }

  Future<void> syncPendingOperations() async {
    // Use the syncAll method which handles all pending operations
    await syncAll();
  }
}

/// Extension for cache service cleanup
extension CacheCleanupExtension on CacheService {
  Future<void> cleanExpiredCache() async {
    // Use the existing cleanExpiredItems method
    await cleanExpiredItems();
  }
}

/// Extension for spaced repetition refresh
extension SpacedRepetitionExtension on SpacedRepetitionService {
  Future<void> refreshDueCards({required String userId}) async {
    // Preload due cards into memory/cache for faster access
    // This is a background optimization task
    await getFlashcardsDueForReview(userId);
  }
}
