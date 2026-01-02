import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/integration_service.dart';
import '../services/ai_timetable_service.dart';
import '../services/adaptive_timetable_service.dart';
import '../services/saturday_exam_scheduler_service.dart';
import '../services/ai/claude_service.dart';
import '../services/document_service.dart';
import '../services/chatgpt_service.dart';
import '../config/environment_config.dart';
import '../config/weekly_schedule_config.dart';
import '../core/result/result.dart';
import '../core/events/app_event_bus.dart';
import '../utils/logger.dart';

/// Timetable provider for managing study schedules with adaptive learning
///
/// Enterprise-grade provider that listens to the AppEventBus for
/// [StudySessionCompletedEvent] and [ExamCompletedEvent] to automatically
/// track completion of scheduled timetable events.
class TimetableProvider extends ChangeNotifier {
  TimetableProvider({required IntegrationService integrationService})
      : _integrationService = integrationService,
        _firestore = FirebaseFirestore.instance {
    // Initialize event bus subscriptions
    _initializeEventListeners();
    // Initialize AI timetable service for adaptive scheduling
    _initializeAITimetableService();
  }

  final IntegrationService _integrationService;
  final FirebaseFirestore _firestore;

  // AI Timetable Service for adaptive scheduling
  late final AITimetableService _aiTimetableService;

  // Adaptive Timetable Service for performance-based adaptation (both lesson and subject)
  final AdaptiveTimetableService _adaptiveTimetableService =
      AdaptiveTimetableService();

  // Saturday Exam Scheduler for weekly Saturday exam scheduling
  late final SaturdayExamSchedulerService _saturdayExamScheduler;

  // Event bus subscriptions
  final List<StreamSubscription<dynamic>> _eventSubscriptions = [];

  Map<String, dynamic>? _timetable;
  List<Map<String, dynamic>> _upcomingSessions = [];
  List<Map<String, dynamic>> _saturdayExams = []; // Saturday exam schedule
  bool _isLoading = false;
  String? _error;
  String? _currentUserId;

  // Adaptation state
  Map<String, dynamic>? _adaptationRecommendations;
  DateTime? _lastAdaptationCheck;
  bool _isAdapting = false;
  int _flashcardReviewsSinceLastAdaptation = 0;
  static const int _flashcardAdaptationThreshold =
      5; // Adapt after 5 flashcard reviews

  // Adaptive scheduling state
  final List<Map<String, dynamic>> _completionHistory = [];
  final int _adaptationThreshold = 10; // Adapt after 10 completions

  // Getters
  Map<String, dynamic>? get timetable => _timetable;
  List<Map<String, dynamic>> get upcomingSessions => _upcomingSessions;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get completionHistory => _completionHistory;
  String? get currentUserId => _currentUserId;
  Map<String, dynamic>? get adaptationRecommendations =>
      _adaptationRecommendations;
  bool get isAdapting => _isAdapting;
  DateTime? get lastAdaptationCheck => _lastAdaptationCheck;
  List<Map<String, dynamic>> get saturdayExams => _saturdayExams;

  /// Initialize AI Timetable Service and Saturday Exam Scheduler
  void _initializeAITimetableService() {
    final claudeService = ClaudeService();

    _aiTimetableService = AITimetableService(
      claudeService: claudeService,
      documentService: DocumentService(
        chatGPTService: ChatGPTService(apiKey: EnvironmentConfig.openAIApiKey),
      ),
    );

    // Initialize Saturday Exam Scheduler
    _saturdayExamScheduler = SaturdayExamSchedulerService(
      claudeService: claudeService,
    );

    Logger.debug('📅 TimetableProvider: AI Timetable Service initialized');
    Logger.debug('📅 TimetableProvider: Saturday Exam Scheduler initialized');
  }

  /// Set the current user ID for event tracking
  void setUserId(String userId) {
    _currentUserId = userId;
    Logger.debug('📅 TimetableProvider: User ID set to $userId');

    // Load Saturday exams when user is set
    _loadSaturdayExams(userId);
  }

  /// Initialize event bus listeners for cross-feature integration
  void _initializeEventListeners() {
    // Listen for study session completions
    _eventSubscriptions.add(
      AppEventBus.instance.on<StudySessionCompletedEvent>().listen(
            _handleStudySessionCompleted,
          ),
    );

    // Listen for exam completions
    _eventSubscriptions.add(
      AppEventBus.instance.on<ExamCompletedEvent>().listen(
            _handleExamCompleted,
          ),
    );

    // Listen for deck imports from marketplace
    _eventSubscriptions.add(
      AppEventBus.instance.on<DeckImportedEvent>().listen(
            _handleDeckImported,
          ),
    );

    Logger.debug('📅 TimetableProvider: Event listeners initialized');
  }

  /// Handle study session completion events
  Future<void> _handleStudySessionCompleted(
    StudySessionCompletedEvent event,
  ) async {
    Logger.info(
        '📅 TimetableProvider received study completion: ${event.sessionId}');

    // Find matching timetable event
    final matchingEvent = _findMatchingTimetableEvent(
      subject: event.subject,
      topic: event.topic,
      eventType: 'study',
      timetableEventId: event.timetableEventId,
    );

    if (matchingEvent != null) {
      // Track completion with adaptive scheduling
      await trackEventCompletion(
        userId: event.userId,
        eventId: matchingEvent['id'] ?? event.sessionId,
        eventTitle:
            matchingEvent['title'] ?? '${event.subject}: ${event.topic}',
        scheduledTime:
            _parseDateTime(matchingEvent['startTime']) ?? event.timestamp,
        completedAt: event.timestamp,
        actualDuration: event.duration,
        subject: event.subject,
        performanceScore: event.masteryScore ?? (event.accuracy / 100),
      );

      // Mark the event as completed in local state
      _markEventCompleted(matchingEvent['id'] ?? event.sessionId);

      Logger.info(
          '✅ Timetable event marked complete: ${matchingEvent['title']}');
    } else if (event.timetableEventId != null) {
      // Direct ID match - track even without local event
      await trackEventCompletion(
        userId: event.userId,
        eventId: event.timetableEventId!,
        eventTitle: '${event.subject}: ${event.topic}',
        scheduledTime: event.timestamp,
        completedAt: event.timestamp,
        actualDuration: event.duration,
        subject: event.subject,
        performanceScore: event.masteryScore ?? (event.accuracy / 100),
      );

      Logger.info('✅ Timetable event tracked by ID: ${event.timetableEventId}');
    } else {
      Logger.debug('ℹ️ No matching timetable event found for study session');
    }

    // GAP #1 FIX: Track flashcard review and trigger AI adaptation if threshold met
    await onFlashcardReviewCompleted(
      userId: event.userId,
      subject: event.subject,
      topic: event.topic,
      accuracy: event.accuracy,
      cardsReviewed: event.cardsStudied,
    );
  }

  /// Handle exam completion events
  Future<void> _handleExamCompleted(ExamCompletedEvent event) async {
    Logger.info(
        '📅 TimetableProvider received exam completion: ${event.examId}');

    // Find matching timetable event
    final matchingEvent = _findMatchingTimetableEvent(
      subject: event.subject,
      topic: event.examTitle,
      eventType: 'exam',
      timetableEventId: event.timetableEventId,
    );

    if (matchingEvent != null || event.timetableEventId != null) {
      await trackEventCompletion(
        userId: event.userId,
        eventId: matchingEvent?['id'] ?? event.timetableEventId ?? event.examId,
        eventTitle: matchingEvent?['title'] ?? event.examTitle,
        scheduledTime:
            _parseDateTime(matchingEvent?['startTime']) ?? event.timestamp,
        completedAt: event.timestamp,
        actualDuration: event.duration,
        subject: event.subject,
        performanceScore: event.percentage / 100,
      );

      if (matchingEvent != null) {
        _markEventCompleted(matchingEvent['id']);
      }

      Logger.info('✅ Exam timetable event marked complete: ${event.examTitle}');
    }
  }

  /// Handle deck imported events from marketplace
  Future<void> _handleDeckImported(DeckImportedEvent event) async {
    Logger.info(
        '📅 TimetableProvider received deck import: ${event.importedDeckId}');

    // Only suggest study session if user has timetable enabled
    if (_currentUserId == null || _currentUserId != event.userId) {
      Logger.debug('ℹ️ Deck import event not for current user');
      return;
    }

    // Extract deck details from metadata
    final title = event.metadata['title'] as String? ?? 'Imported Deck';
    final subject = event.metadata['subject'] as String? ?? 'General';
    final cardCount = event.cardCount;

    // Suggest a study session based on deck size
    // Small decks: 15min, Medium: 30min, Large: 45min+
    int suggestedDuration;
    if (cardCount <= 10) {
      suggestedDuration = 15;
    } else if (cardCount <= 25) {
      suggestedDuration = 30;
    } else {
      suggestedDuration = 45;
    }

    // Create suggested study event
    final suggestedEvent = {
      'id': 'suggested_${event.importedDeckId}',
      'title': 'Review: $title',
      'description':
          'Review your newly acquired flashcard deck ($cardCount cards)',
      'subject': subject,
      'eventType': 'flashcard_review',
      'duration': suggestedDuration,
      'deckId': event.importedDeckId,
      'source': 'marketplace_import',
      'isSuggested': true,
      'suggestedAt': DateTime.now().toIso8601String(),
    };

    // Add to upcoming sessions for user to consider
    _upcomingSessions.insert(0, suggestedEvent);
    notifyListeners();

    Logger.info(
        '✅ Suggested ${suggestedDuration}min study session for imported deck: $title');
  }

  /// Find a matching timetable event based on subject/topic/time
  Map<String, dynamic>? _findMatchingTimetableEvent({
    required String subject,
    required String topic,
    required String eventType,
    String? timetableEventId,
  }) {
    // First try direct ID match
    if (timetableEventId != null) {
      final directMatch = _upcomingSessions.firstWhere(
        (e) => e['id'] == timetableEventId,
        orElse: () => <String, dynamic>{},
      );
      if (directMatch.isNotEmpty) return directMatch;
    }

    // Then try subject/topic match for today's events
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    for (final event in _upcomingSessions) {
      final eventTime = _parseDateTime(event['startTime']);
      if (eventTime == null) continue;

      // Check if event is today
      if (eventTime.isBefore(todayStart) || eventTime.isAfter(todayEnd)) {
        continue;
      }

      // Check if already completed
      if (event['completed'] == true) continue;

      // Match by subject and topic (case-insensitive)
      final eventSubject = (event['subject'] ?? '').toString().toLowerCase();
      final eventTopic =
          (event['topic'] ?? event['title'] ?? '').toString().toLowerCase();
      final eventEventType = (event['type'] ?? '').toString().toLowerCase();

      if ((eventSubject.contains(subject.toLowerCase()) ||
              subject.toLowerCase().contains(eventSubject)) &&
          (eventTopic.contains(topic.toLowerCase()) ||
              topic.toLowerCase().contains(eventTopic))) {
        return event;
      }

      // Also match by event type if subject matches
      if (eventEventType == eventType.toLowerCase() &&
          eventSubject.contains(subject.toLowerCase())) {
        return event;
      }
    }

    return null;
  }

  /// Mark an event as completed in local state
  void _markEventCompleted(String eventId) {
    final index = _upcomingSessions.indexWhere((e) => e['id'] == eventId);
    if (index != -1) {
      _upcomingSessions[index]['completed'] = true;
      _upcomingSessions[index]['completedAt'] =
          DateTime.now().toIso8601String();
      notifyListeners();
    }
  }

  /// Parse datetime from various formats
  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Load timetable
  Future<void> loadTimetable() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getTimetable();
      if (result.isSuccess) {
        _timetable = result.data?.isNotEmpty ?? false ? result.data![0] : null;
        _error = null;

        // GAP #5 FIX: Trigger periodic adaptation check on timetable load
        await checkAndTriggerPeriodicAdaptation();

        // Load adaptation recommendations for UI display
        await loadAdaptationRecommendations();
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Load upcoming sessions
  Future<void> loadUpcomingSessions() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getUpcomingSessions();
      if (result.isSuccess) {
        _upcomingSessions = result.data ?? [];
        _error = null;

        // GAP #5 FIX: Also check adaptation on sessions load
        await checkAndTriggerPeriodicAdaptation();
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Generate timetable
  Future<Result<Map<String, dynamic>>> generateTimetable({
    required Map<String, dynamic> preferences,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.generateTimetable(
        preferences: preferences,
      );

      if (result.isSuccess) {
        _timetable = result.data;
      }

      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Update session
  Future<Result<bool>> updateSession({
    required String sessionId,
    required Map<String, dynamic> updates,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.updateSession(
        sessionId: sessionId,
        updates: updates,
      );

      if (result.isSuccess) {
        // Refresh timetable
        await loadTimetable();
      }

      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  // Additional getters for UI
  List<Map<String, dynamic>> get upcomingEvents => _upcomingSessions;

  /// Add a new event
  void addEvent(Map<String, dynamic> event) {
    _upcomingSessions.add(event);
    notifyListeners();
  }

  /// Update an existing event
  void updateEvent(Map<String, dynamic> updatedEvent) {
    final index = _upcomingSessions
        .indexWhere((event) => event['id'] == updatedEvent['id']);

    if (index != -1) {
      _upcomingSessions[index] = updatedEvent;
      notifyListeners();
    }
  }

  /// Get events for a specific day and hour (for week view)
  List<Map<String, dynamic>> getEventsForDayAndHour(String day, int hour) {
    // This is a simplified implementation
    // In a real app, you'd filter the events based on day and hour
    return _upcomingSessions.where((event) {
      final eventDay = event['day'] ?? '';
      final eventHour = event['hour'] ?? 0;
      return eventDay.toLowerCase() == day.toLowerCase() && eventHour == hour;
    }).toList();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Track event completion for adaptive scheduling
  Future<void> trackEventCompletion({
    required String userId,
    required String eventId,
    required String eventTitle,
    required DateTime scheduledTime,
    required DateTime completedAt,
    required Duration actualDuration,
    required String subject,
    double? performanceScore,
  }) async {
    try {
      final completionData = {
        'userId': userId,
        'eventId': eventId,
        'eventTitle': eventTitle,
        'scheduledTime': scheduledTime.toIso8601String(),
        'completedAt': completedAt.toIso8601String(),
        'wasOnTime':
            completedAt.difference(scheduledTime).inMinutes.abs() <= 15,
        'actualDuration': actualDuration.inMinutes,
        'subject': subject,
        'performanceScore': performanceScore,
        'dayOfWeek': scheduledTime.weekday,
        'hourOfDay': scheduledTime.hour,
        'timestamp': FieldValue.serverTimestamp(),
      };

      // Save to Firestore
      await _firestore
          .collection('timetable_completions')
          .doc(userId)
          .collection('completions')
          .add(completionData);

      // Add to local history
      _completionHistory.add(completionData);

      Logger.info('Event completion tracked: $eventTitle');

      // Check if we should trigger adaptation
      if (_completionHistory.length >= _adaptationThreshold) {
        await _adaptSchedule(userId);
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Error tracking event completion: $e');
    }
  }

  /// Adaptive scheduling: Learn from completion patterns
  Future<void> _adaptSchedule(String userId) async {
    try {
      Logger.info('Starting adaptive scheduling analysis...');

      // Fetch recent completion history
      final snapshot = await _firestore
          .collection('timetable_completions')
          .doc(userId)
          .collection('completions')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      final completions = snapshot.docs.map((doc) => doc.data()).toList();

      if (completions.isEmpty) {
        Logger.warning('No completion history for adaptation');
        return;
      }

      // Analyze patterns
      final patterns = _analyzeCompletionPatterns(completions);

      // Store adaptation insights
      await _firestore.collection('timetable_adaptations').doc(userId).set({
        'lastAdaptation': FieldValue.serverTimestamp(),
        'patterns': patterns,
        'totalCompletions': completions.length,
      }, SetOptions(merge: true));

      Logger.info(
          'Adaptive scheduling complete: ${patterns.length} patterns identified');

      // Reset counter
      _completionHistory.clear();
    } catch (e) {
      Logger.error('Error during adaptive scheduling: $e');
    }
  }

  /// Analyze completion patterns to identify optimization opportunities
  Map<String, dynamic> _analyzeCompletionPatterns(
    List<Map<String, dynamic>> completions,
  ) {
    final patterns = <String, dynamic>{};

    // 1. Time slot success rates
    final timeSlotSuccess = <int, List<bool>>{};
    for (final completion in completions) {
      final hour = completion['hourOfDay'] as int?;
      final wasOnTime = completion['wasOnTime'] as bool? ?? false;
      if (hour != null) {
        timeSlotSuccess.putIfAbsent(hour, () => []).add(wasOnTime);
      }
    }

    // Calculate success rate per hour
    final hourlySuccessRate = <int, double>{};
    timeSlotSuccess.forEach((hour, successes) {
      final rate = successes.where((s) => s).length / successes.length;
      hourlySuccessRate[hour] = rate;
    });
    patterns['hourlySuccessRate'] = hourlySuccessRate;

    // 2. Day of week patterns
    final dayOfWeekSuccess = <int, List<bool>>{};
    for (final completion in completions) {
      final day = completion['dayOfWeek'] as int?;
      final wasOnTime = completion['wasOnTime'] as bool? ?? false;
      if (day != null) {
        dayOfWeekSuccess.putIfAbsent(day, () => []).add(wasOnTime);
      }
    }

    final dailySuccessRate = <int, double>{};
    dayOfWeekSuccess.forEach((day, successes) {
      final rate = successes.where((s) => s).length / successes.length;
      dailySuccessRate[day] = rate;
    });
    patterns['dailySuccessRate'] = dailySuccessRate;

    // 3. Subject-specific patterns
    final subjectPerformance = <String, List<double>>{};
    for (final completion in completions) {
      final subject = completion['subject'] as String?;
      final score = completion['performanceScore'] as double?;
      if (subject != null && score != null) {
        subjectPerformance.putIfAbsent(subject, () => []).add(score);
      }
    }

    final subjectAvgPerformance = <String, double>{};
    subjectPerformance.forEach((subject, scores) {
      final avg = scores.reduce((a, b) => a + b) / scores.length;
      subjectAvgPerformance[subject] = avg;
    });
    patterns['subjectPerformance'] = subjectAvgPerformance;

    // 4. Problematic time slots (low success rate)
    final problematicSlots = hourlySuccessRate.entries
        .where((entry) => entry.value < 0.6) // Less than 60% success
        .map((entry) => entry.key)
        .toList();
    patterns['problematicTimeSlots'] = problematicSlots;

    // 5. Optimal time slots (high success rate)
    final optimalSlots = hourlySuccessRate.entries
        .where((entry) => entry.value >= 0.8) // 80% or higher success
        .map((entry) => entry.key)
        .toList();
    patterns['optimalTimeSlots'] = optimalSlots;

    return patterns;
  }

  /// Get adaptation recommendations
  Future<Map<String, dynamic>?> getAdaptationRecommendations(
    String userId,
  ) async {
    try {
      final doc = await _firestore
          .collection('timetable_adaptations')
          .doc(userId)
          .get();

      if (!doc.exists) return null;

      return doc.data();
    } catch (e) {
      Logger.error('Error fetching adaptation recommendations: $e');
      return null;
    }
  }

  /// Apply adaptive recommendations to update timetable
  Future<void> applyAdaptiveRecommendations(
    String userId,
    Map<String, dynamic> recommendations,
  ) async {
    try {
      Logger.info('Applying adaptive recommendations...');

      final patterns = recommendations['patterns'] as Map<String, dynamic>?;
      if (patterns == null) return;

      final problematicSlots =
          patterns['problematicTimeSlots'] as List<dynamic>? ?? [];
      final optimalSlots = patterns['optimalTimeSlots'] as List<dynamic>? ?? [];

      // Update upcoming sessions that fall in problematic time slots
      for (final session in _upcomingSessions) {
        final scheduledTime = session['scheduledTime'] as String?;
        if (scheduledTime != null) {
          final dateTime = DateTime.parse(scheduledTime);
          final hour = dateTime.hour;

          // If session is in problematic slot, suggest moving to optimal slot
          if (problematicSlots.contains(hour) && optimalSlots.isNotEmpty) {
            final newHour = optimalSlots.first as int;
            final newTime = DateTime(
              dateTime.year,
              dateTime.month,
              dateTime.day,
              newHour,
              dateTime.minute,
            );

            // Update session time
            session['scheduledTime'] = newTime.toIso8601String();
            session['adaptedFromHour'] = hour;
            session['adaptedToHour'] = newHour;

            Logger.info(
              'Adapted session "${session['title']}" from $hour:00 to $newHour:00',
            );
          }
        }
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Error applying adaptive recommendations: $e');
    }
  }

  /// Accept an adaptation - user confirms AI suggestion
  Future<Result<bool>> acceptAdaptation({
    required String userId,
    required String eventId,
    required Map<String, dynamic> event,
  }) async {
    try {
      Logger.info('Accepting adaptation for event: $eventId');

      // Update event flags
      event['wasAdapted'] = false;
      event['isAdapted'] = false;
      event['adaptationAccepted'] = true;
      event['adaptationAcceptedAt'] = DateTime.now().toIso8601String();

      // Persist to Firestore
      await _firestore
          .collection('timetable_events')
          .doc(userId)
          .collection('events')
          .doc(eventId)
          .update({
        'wasAdapted': false,
        'isAdapted': false,
        'adaptationAccepted': true,
        'adaptationAcceptedAt': FieldValue.serverTimestamp(),
      });

      // Log acceptance for AI learning
      await _firestore
          .collection('timetable_adaptations')
          .doc(userId)
          .collection('history')
          .add({
        'eventId': eventId,
        'eventTitle': event['title'],
        'action': 'accepted',
        'timestamp': FieldValue.serverTimestamp(),
        'adaptedFromHour': event['adaptedFromHour'],
        'adaptedToHour': event['adaptedToHour'],
      });

      Logger.info('Adaptation accepted and persisted for event: $eventId');
      notifyListeners();

      return Result.success(true);
    } catch (e) {
      Logger.error('Error accepting adaptation: $e');
      return Result.error('Failed to accept adaptation: $e');
    }
  }

  /// Reject an adaptation - user reverts to original schedule
  Future<Result<bool>> rejectAdaptation({
    required String userId,
    required String eventId,
    required Map<String, dynamic> event,
  }) async {
    try {
      Logger.info('Rejecting adaptation for event: $eventId');

      // Restore original time
      final originalStartTime = event['originalStartTime'] as String?;
      final originalEndTime = event['originalEndTime'] as String?;

      if (originalStartTime != null) {
        event['startTime'] = originalStartTime;
      }
      if (originalEndTime != null) {
        event['endTime'] = originalEndTime;
      }

      // Update event flags
      event['wasAdapted'] = false;
      event['isAdapted'] = false;
      event['adaptationRejected'] = true;
      event['adaptationRejectedAt'] = DateTime.now().toIso8601String();

      // Build update map
      final updates = <String, dynamic>{
        'wasAdapted': false,
        'isAdapted': false,
        'adaptationRejected': true,
        'adaptationRejectedAt': FieldValue.serverTimestamp(),
      };

      // Add restored times if available
      if (originalStartTime != null) {
        updates['startTime'] = originalStartTime;
      }
      if (originalEndTime != null) {
        updates['endTime'] = originalEndTime;
      }

      // Persist to Firestore
      await _firestore
          .collection('timetable_events')
          .doc(userId)
          .collection('events')
          .doc(eventId)
          .update(updates);

      // Log rejection for AI learning
      await _firestore
          .collection('timetable_adaptations')
          .doc(userId)
          .collection('history')
          .add({
        'eventId': eventId,
        'eventTitle': event['title'],
        'action': 'rejected',
        'timestamp': FieldValue.serverTimestamp(),
        'adaptedFromHour': event['adaptedFromHour'],
        'adaptedToHour': event['adaptedToHour'],
        'restoredStartTime': originalStartTime,
        'restoredEndTime': originalEndTime,
      });

      Logger.info('Adaptation rejected and reverted for event: $eventId');
      notifyListeners();

      return Result.success(true);
    } catch (e) {
      Logger.error('Error rejecting adaptation: $e');
      return Result.error('Failed to reject adaptation: $e');
    }
  }

  // ============================================================
  // GAP #1 FIX: AI Adaptation Trigger Methods
  // ============================================================

  /// Trigger AI-based timetable adaptation based on flashcard performance
  ///
  /// This method bridges the gap between flashcard reviews and timetable adjustments.
  /// Called after flashcard sessions complete or periodically.
  ///
  /// Handles BOTH paths:
  /// 1. Lesson-based adaptation (AI-generated courses)
  /// 2. Subject-based adaptation (imported/manual flashcards)
  Future<Result<Map<String, dynamic>>> triggerAIAdaptation() async {
    if (_currentUserId == null) {
      return Result.error('User ID not set');
    }

    if (_isAdapting) {
      Logger.info('📅 Adaptation already in progress, skipping...');
      return Result.error('Adaptation already in progress');
    }

    try {
      _isAdapting = true;
      notifyListeners();

      Logger.info(
          '📅 Triggering AI timetable adaptation for user: $_currentUserId');

      final allAdjustments = <Map<String, dynamic>>[];
      var lessonAdaptationResult = <String, dynamic>{};
      var subjectAdaptationCount = 0;

      // ======================================================================
      // PATH 1: Lesson-based adaptation (AI-generated courses)
      // ======================================================================
      final timetableId = await _getActiveTimetableId(_currentUserId!);

      if (timetableId != null) {
        // Call AITimetableService to adapt based on lesson performance
        lessonAdaptationResult =
            await _aiTimetableService.adaptTimetableBasedOnPerformance(
          userId: _currentUserId!,
          timetableId: timetableId,
        );

        if (lessonAdaptationResult['success'] == true &&
            lessonAdaptationResult['adjustments'] != null) {
          final adjustments =
              lessonAdaptationResult['adjustments'] as List<dynamic>;
          for (final adjustment in adjustments) {
            allAdjustments.add(adjustment as Map<String, dynamic>);
            _markEventAsAdapted(adjustment);
          }
          Logger.info(
              '📅 Lesson-based adaptation: ${adjustments.length} adjustments');
        }
      } else {
        Logger.info('📅 No active timetable found, skipping lesson adaptation');
      }

      // ======================================================================
      // PATH 2: Subject-based adaptation (imported/manual flashcards)
      // ======================================================================
      try {
        final subjectResults = await _adaptiveTimetableService.adaptAllSubjects(
          userId: _currentUserId!,
          applyChanges: true,
        );

        for (final result in subjectResults) {
          subjectAdaptationCount += result.adjustmentsMade.length;
          for (final adj in result.adjustmentsMade) {
            allAdjustments.add({
              'type': 'subject',
              'subjectId': adj.subjectId,
              'topic': adj.topic,
              'action': adj.action,
              'reason': adj.reason,
              'currentTimeMinutes': adj.currentTimeMinutes,
              'newTimeMinutes': adj.newTimeMinutes,
              'timeDeltaMinutes': adj.timeDeltaMinutes,
              'accuracyRate': adj.accuracyRate,
              'masteryLevel': adj.masteryLevel,
            });
          }
        }

        if (subjectAdaptationCount > 0) {
          Logger.info(
              '📅 Subject-based adaptation: $subjectAdaptationCount adjustments across ${subjectResults.length} subjects');
        }
      } catch (e) {
        Logger.error('📅 Error during subject adaptation: $e');
        // Continue - don't fail the whole adaptation if subject fails
      }

      // ======================================================================
      // Update local state
      // ======================================================================
      _lastAdaptationCheck = DateTime.now();
      _flashcardReviewsSinceLastAdaptation = 0;

      // Combine results
      final combinedResult = <String, dynamic>{
        'success': true,
        'message':
            'Adaptation complete: ${allAdjustments.length} total adjustments',
        'adjustments': allAdjustments,
        'lessonAdjustments': lessonAdaptationResult['adjustments'] ?? [],
        'subjectAdjustmentCount': subjectAdaptationCount,
      };

      if (allAdjustments.isNotEmpty) {
        _adaptationRecommendations = combinedResult;

        // Trigger Saturday exam reschedule when timetable is adapted
        // This ensures exams are regenerated based on updated coverage
        await triggerSaturdayExamReschedule();
      }

      Logger.info(
          '📅 AI adaptation complete: ${allAdjustments.length} total adjustments (lessons + subjects)');

      _isAdapting = false;
      notifyListeners();

      return Result.success(combinedResult);
    } catch (e) {
      Logger.error('📅 Error during AI adaptation: $e');
      _isAdapting = false;
      notifyListeners();
      return Result.error('AI adaptation failed: $e');
    }
  }

  /// Get the active timetable ID for the user
  Future<String?> _getActiveTimetableId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.first.id;
      }

      // Fallback: get the most recent timetable
      final fallbackSnapshot = await _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      return fallbackSnapshot.docs.isNotEmpty
          ? fallbackSnapshot.docs.first.id
          : null;
    } catch (e) {
      Logger.error('Error getting active timetable ID: $e');
      return null;
    }
  }

  /// Mark an event as adapted in local state
  void _markEventAsAdapted(Map<String, dynamic> adjustment) {
    final topic = adjustment['topic'] as String?;
    if (topic == null) return;

    for (var i = 0; i < _upcomingSessions.length; i++) {
      final event = _upcomingSessions[i];
      final eventTopic =
          event['topicTitle'] ?? event['topic'] ?? event['title'];

      if (eventTopic?.toString().contains(topic) == true) {
        _upcomingSessions[i] = {
          ...event,
          'isAdapted': true,
          'wasAdapted': true,
          'adaptationReason': adjustment['reason'],
          'adaptationAction': adjustment['action'],
          'originalStartTime': event['startTime'],
          'originalEndTime': event['endTime'],
        };
        break;
      }
    }
  }

  /// Track flashcard review completion and trigger adaptation if threshold met
  ///
  /// Called from StudyProvider after flashcard sessions complete.
  /// Supports both lesson-based and subject-based flashcards:
  /// - If subjectId is provided and no lessonId, triggers subject-based adaptation
  /// - Otherwise triggers full AI adaptation (both lesson and subject)
  ///
  /// Race condition protection: Counter is reset atomically before triggering
  /// adaptation to prevent multiple concurrent adaptation calls.
  Future<void> onFlashcardReviewCompleted({
    required String userId,
    required String subject,
    required String topic,
    required double accuracy,
    required int cardsReviewed,
    String? subjectId, // Optional: for targeted subject adaptation
  }) async {
    // Skip if adaptation is already in progress (race condition protection)
    if (_isAdapting) {
      Logger.debug('📅 Skipping review tracking - adaptation already in progress');
      return;
    }

    _flashcardReviewsSinceLastAdaptation++;

    Logger.info(
        '📅 Flashcard review tracked: $_flashcardReviewsSinceLastAdaptation/$_flashcardAdaptationThreshold (subject: ${subjectId ?? 'N/A'})');

    // Check if we should trigger AI adaptation
    // Use >= instead of == to handle edge cases where counter might exceed threshold
    if (_flashcardReviewsSinceLastAdaptation >= _flashcardAdaptationThreshold) {
      // Reset counter BEFORE triggering adaptation to prevent duplicate triggers
      // This is the critical fix for the race condition
      final countAtTrigger = _flashcardReviewsSinceLastAdaptation;
      _flashcardReviewsSinceLastAdaptation = 0;
      
      Logger.info(
          '📅 Flashcard threshold reached ($countAtTrigger reviews), triggering AI adaptation...');
      
      // Fire and forget - don't await to prevent blocking
      // The _isAdapting flag in triggerAIAdaptation will prevent concurrent calls
      triggerAIAdaptation().then((_) {
        Logger.info('📅 AI adaptation completed');
      }).catchError((e) {
        Logger.error('📅 Adaptation failed: $e');
        // On failure, restore partial count to not lose progress completely
        _flashcardReviewsSinceLastAdaptation += (countAtTrigger ~/ 2);
      });
    }
  }

  /// Trigger subject-specific adaptation (for imported flashcards)
  ///
  /// Call this after completing a review session for imported/manual flashcards
  /// to immediately adapt that subject's study time allocation.
  Future<Result<TimetableAdaptationResult>> triggerSubjectAdaptation({
    required String subjectId,
  }) async {
    if (_currentUserId == null) {
      return Result.error('User ID not set');
    }

    try {
      Logger.info('📅 Triggering subject-specific adaptation for: $subjectId');

      final result = await _adaptiveTimetableService.adaptSubjectTimetable(
        userId: _currentUserId!,
        subjectId: subjectId,
        applyChanges: true,
      );

      if (result.adjustmentsMade.isNotEmpty) {
        Logger.info(
            '📅 Subject adaptation complete: ${result.adjustmentsMade.length} adjustments');
        Logger.info(result.getSummary());
      } else {
        Logger.info(
            '📅 Subject performance is optimal - no adjustments needed');
      }

      notifyListeners();
      return Result.success(result);
    } catch (e) {
      Logger.error('📅 Subject adaptation failed: $e');
      return Result.error('Subject adaptation failed: $e');
    }
  }

  /// Get adaptation status for a specific subject
  Future<AdaptationStatus> getSubjectAdaptationStatus(String subjectId) async {
    if (_currentUserId == null) {
      return AdaptationStatus(
        totalTopics: 0,
        masteredTopics: 0,
        proficientTopics: 0,
        strugglingTopics: 0,
        pendingAdjustments: 0,
        recommendedAction: 'User not logged in',
        potentialTimeSaved: Duration.zero,
        potentialTimeAdded: Duration.zero,
      );
    }

    return await _adaptiveTimetableService.getSubjectAdaptationStatus(
      userId: _currentUserId!,
      subjectId: subjectId,
    );
  }

  // ============================================================
  // GAP #5 FIX: Periodic Adaptation Check
  // ============================================================

  /// Check if adaptation is needed on timetable load
  ///
  /// Called when loading timetable or refreshing schedule
  Future<void> checkAndTriggerPeriodicAdaptation() async {
    if (_currentUserId == null) return;

    // Check if enough time has passed since last adaptation (24 hours)
    if (_lastAdaptationCheck != null) {
      final hoursSinceLastCheck =
          DateTime.now().difference(_lastAdaptationCheck!).inHours;
      if (hoursSinceLastCheck < 24) {
        Logger.debug(
            '📅 Skipping periodic adaptation - last check was $hoursSinceLastCheck hours ago');
        return;
      }
    }

    // Check if there are enough completions to warrant adaptation
    final completionCount = await _getRecentCompletionCount(_currentUserId!);
    if (completionCount >= 5) {
      Logger.info(
          '📅 Periodic adaptation check triggered ($completionCount recent completions)');
      await triggerAIAdaptation();
    }
  }

  /// Get count of recent completions (last 7 days)
  Future<int> _getRecentCompletionCount(String userId) async {
    try {
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));

      final snapshot = await _firestore
          .collection('timetable_completions')
          .doc(userId)
          .collection('completions')
          .where('timestamp', isGreaterThan: Timestamp.fromDate(sevenDaysAgo))
          .get();

      return snapshot.docs.length;
    } catch (e) {
      Logger.error('Error getting recent completion count: $e');
      return 0;
    }
  }

  /// Load adaptation recommendations from Firestore
  Future<void> loadAdaptationRecommendations() async {
    if (_currentUserId == null) return;

    try {
      final recommendations =
          await getAdaptationRecommendations(_currentUserId!);
      _adaptationRecommendations = recommendations;
      notifyListeners();
    } catch (e) {
      Logger.error('Error loading adaptation recommendations: $e');
    }
  }

  /// Get events that have been adapted and need user confirmation
  List<Map<String, dynamic>> getAdaptedEventsNeedingConfirmation() {
    return _upcomingSessions
        .where((event) =>
            (event['isAdapted'] == true || event['wasAdapted'] == true) &&
            event['adaptationAccepted'] != true &&
            event['adaptationRejected'] != true)
        .toList();
  }

  /// Dispose of event bus subscriptions
  ///
  /// IMPORTANT: Must be called when the provider is no longer needed
  /// to prevent memory leaks from event bus subscriptions.
  @override
  void dispose() {
    Logger.debug(
        '📅 TimetableProvider: Disposing ${_eventSubscriptions.length} subscriptions');

    for (final subscription in _eventSubscriptions) {
      subscription.cancel();
    }
    _eventSubscriptions.clear();

    super.dispose();
  }

  // =========================================================================
  // SATURDAY EXAM SCHEDULING (Weekly Schedule System)
  // =========================================================================

  /// Load Saturday exam schedule for current user
  Future<void> _loadSaturdayExams(String userId) async {
    try {
      final nextSaturday = WeeklyScheduleConfig.getNextSaturday(DateTime.now());

      // Query for this Saturday's exam schedule
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('saturday_exam_schedules')
          .where('saturday',
              isGreaterThanOrEqualTo: Timestamp.fromDate(
                nextSaturday.subtract(const Duration(days: 1)),
              ))
          .orderBy('saturday')
          .limit(2) // Get this week and next week
          .get();

      _saturdayExams = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'id': doc.id,
        };
      }).toList();

      Logger.info('📅 Loaded ${_saturdayExams.length} Saturday exam schedules');
      notifyListeners();
    } catch (e) {
      Logger.error('Error loading Saturday exams: $e');
    }
  }

  /// Schedule Saturday exams for the upcoming week
  ///
  /// This should be called:
  /// - After timetable generation
  /// - On Friday evenings (via background job)
  /// - Manually by user request
  Future<Result<Map<String, dynamic>>> scheduleSaturdayExams({
    DateTime? targetSaturday,
  }) async {
    if (_currentUserId == null) {
      return Result.error('No user logged in');
    }

    try {
      _setLoading(true);

      final result = await _saturdayExamScheduler.scheduleWeeklyExams(
        userId: _currentUserId!,
        targetSaturday: targetSaturday,
      );

      if (result.success) {
        // Reload Saturday exams after scheduling
        await _loadSaturdayExams(_currentUserId!);

        // Also add exams to upcoming sessions for unified view
        _addSaturdayExamsToUpcomingSessions(result);

        Logger.info(
            '✅ Saturday exams scheduled: ${result.scheduledExams.length} exams');

        return Result.success({
          'examCount': result.scheduledExams.length,
          'saturday': result.saturday.toIso8601String(),
          'exams': result.scheduledExams.map((e) => e.toMap()).toList(),
        });
      } else {
        return Result.error(
            result.error ?? 'Failed to schedule Saturday exams');
      }
    } catch (e) {
      Logger.error('Error scheduling Saturday exams: $e');
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Add scheduled Saturday exams to upcoming sessions for unified timetable view
  void _addSaturdayExamsToUpcomingSessions(SaturdayExamScheduleResult result) {
    for (final exam in result.scheduledExams) {
      final examEvent = {
        'id': exam.examId,
        'title': '${exam.subject} Weekly Exam',
        'subject': exam.subject,
        'type': 'exam',
        'eventType': 'saturday_exam',
        'dayType': 'exam', // Saturday = exam day
        'startTime': exam.timeSlot.startTime.toIso8601String(),
        'endTime': exam.timeSlot.endTime.toIso8601String(),
        'duration': WeeklyScheduleConfig.examDurationMinutes,
        'day': 'Saturday',
        'hour': exam.timeSlot.startTime.hour,
        'isScheduled': true,
        'isSaturdayExam': true,
        'examId': exam.examId,
        'questionCount': exam.questionCount,
        'topics': exam.topicsCovered,
        'difficulty': 'medium', // Default difficulty for Saturday exams
      };

      // Remove any existing exam for same subject on same day
      _upcomingSessions.removeWhere((e) =>
          e['subject'] == exam.subject &&
          e['eventType'] == 'saturday_exam' &&
          e['day'] == 'Saturday');

      _upcomingSessions.add(examEvent);
    }

    // Sort sessions by start time
    _upcomingSessions.sort((a, b) {
      final aTime = DateTime.tryParse(a['startTime'] ?? '') ?? DateTime.now();
      final bTime = DateTime.tryParse(b['startTime'] ?? '') ?? DateTime.now();
      return aTime.compareTo(bTime);
    });

    notifyListeners();
  }

  /// Get upcoming Saturday exams for display in dashboard/timetable
  List<Map<String, dynamic>> getUpcomingSaturdayExams() {
    return _upcomingSessions
        .where((e) =>
            e['eventType'] == 'saturday_exam' || e['isSaturdayExam'] == true)
        .toList();
  }

  /// Get today's schedule respecting weekly schedule rules
  ///
  /// Returns appropriate events based on day type:
  /// - Mon-Fri: Study sessions only
  /// - Saturday: Exams only
  /// - Sunday: Empty (rest day)
  List<Map<String, dynamic>> getTodaysSchedule() {
    final today = DateTime.now();
    final dayType = WeeklyScheduleConfig.getDayType(today);

    switch (dayType) {
      case StudyDayType.study:
        // Return study sessions for today
        return _upcomingSessions.where((e) {
          final eventTime = DateTime.tryParse(e['startTime'] ?? '');
          if (eventTime == null) return false;
          return eventTime.day == today.day &&
              eventTime.month == today.month &&
              eventTime.year == today.year &&
              e['eventType'] != 'saturday_exam';
        }).toList();

      case StudyDayType.exam:
        // Return Saturday exams
        return getUpcomingSaturdayExams().where((e) {
          final eventTime = DateTime.tryParse(e['startTime'] ?? '');
          if (eventTime == null) return false;
          return eventTime.day == today.day &&
              eventTime.month == today.month &&
              eventTime.year == today.year;
        }).toList();

      case StudyDayType.free:
        // Sunday is rest day - no events
        return [];
    }
  }

  /// Get the day type for today (study/exam/free)
  StudyDayType getTodayDayType() {
    return WeeklyScheduleConfig.getDayType(DateTime.now());
  }

  /// Check if today is an exam day (Saturday)
  bool get isExamDay => WeeklyScheduleConfig.isExamDay(DateTime.now());

  /// Check if today is a free day (Sunday)
  bool get isFreeDay => WeeklyScheduleConfig.isFreeDay(DateTime.now());

  /// Check if today is a study day (Mon-Fri)
  bool get isStudyDay => WeeklyScheduleConfig.isStudyDay(DateTime.now());

  /// Trigger Saturday exam scheduling after timetable adaptation
  ///
  /// Called automatically when adaptive service updates the timetable
  Future<void> triggerSaturdayExamReschedule() async {
    if (_currentUserId == null) return;

    // Only reschedule if it's before Saturday
    final today = DateTime.now();
    if (today.weekday == DateTime.saturday ||
        today.weekday == DateTime.sunday) {
      Logger.info('📅 Skipping Saturday reschedule - already weekend');
      return;
    }

    Logger.info('📅 Triggering Saturday exam reschedule after adaptation');
    await scheduleSaturdayExams();
  }

  // ==========================================================================
  // COURSE RESCHEDULING - Shift all lessons for a course to new day/time
  // ==========================================================================

  /// Reschedule all lessons for a course to a new day and time
  ///
  /// When a user changes a course's day/time, this method:
  /// 1. Finds all lessons belonging to that course
  /// 2. Shifts them to the new day of the week
  /// 3. Updates the start/end times for all lessons
  /// 4. Persists changes to Firestore
  /// 5. Updates local state
  ///
  /// [courseId] - The ID of the course to reschedule
  /// [courseTitle] - The title/subject of the course (for matching)
  /// [newDayOfWeek] - The new day (1=Monday, 7=Sunday)
  /// [newStartTime] - The new start time (e.g., TimeOfDay(hour: 9, minute: 0))
  /// [newEndTime] - The new end time (e.g., TimeOfDay(hour: 10, minute: 30))
  /// [applyToFutureLessons] - Whether to apply to future lessons only (default: true)
  Future<Result<CourseRescheduleResult>> rescheduleCourseLessons({
    required String courseId,
    required String courseTitle,
    required int newDayOfWeek,
    required TimeOfDay newStartTime,
    required TimeOfDay newEndTime,
    bool applyToFutureLessons = true,
  }) async {
    if (_currentUserId == null) {
      return Result.error('User ID not set');
    }

    // ========================================================================
    // VALIDATE: Only allow scheduling on study days (Monday-Friday)
    // Saturday is for exams, Sunday is free day
    // ========================================================================
    if (!WeeklyScheduleConfig.studyDays.contains(newDayOfWeek)) {
      final dayName = _getDayName(newDayOfWeek);
      if (newDayOfWeek == DateTime.saturday) {
        return Result.error(
            '$dayName is exam day - lessons can only be scheduled Monday-Friday');
      } else if (newDayOfWeek == DateTime.sunday) {
        return Result.error(
            '$dayName is a rest day - lessons can only be scheduled Monday-Friday');
      }
      return Result.error(
          'Lessons can only be scheduled on study days (Monday-Friday)');
    }

    try {
      _setLoading(true);
      Logger.info(
          '📅 Rescheduling course "$courseTitle" to day $newDayOfWeek, ${newStartTime.format(_placeholderContext)} - ${newEndTime.format(_placeholderContext)}');

      int lessonsUpdated = 0;
      int lessonsSkipped = 0;
      final updatedLessonIds = <String>[];
      final today = DateTime.now();

      // ======================================================================
      // Step 1: Get active timetable
      // ======================================================================
      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(_currentUserId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (timetableSnapshot.docs.isEmpty) {
        Logger.warning('📅 No active timetable found');
        _setLoading(false);
        return Result.error('No active timetable found');
      }

      final timetableDoc = timetableSnapshot.docs.first;
      final timetableData = timetableDoc.data();
      final timetableId = timetableDoc.id;

      // ======================================================================
      // Step 2: Find and update lessons in the timetable structure
      // ======================================================================
      final weeklySchedule =
          timetableData['weeklySchedule'] as List<dynamic>? ?? [];
      final dailyLessons =
          timetableData['dailyLessons'] as List<dynamic>? ?? [];

      final updatedWeeklySchedule = <Map<String, dynamic>>[];
      final updatedDailyLessons = <Map<String, dynamic>>[];

      // Process weeklySchedule structure
      for (final week in weeklySchedule) {
        final weekMap = Map<String, dynamic>.from(week as Map<String, dynamic>);
        final lessons =
            List<Map<String, dynamic>>.from(weekMap['lessons'] ?? []);

        final updatedLessons = <Map<String, dynamic>>[];

        for (final lesson in lessons) {
          final lessonMap = Map<String, dynamic>.from(lesson);
          final lessonCourseId = lessonMap['courseId'] as String? ?? '';
          final lessonSubject = lessonMap['subject'] as String? ?? '';

          // Check if this lesson belongs to the course being rescheduled
          final matchesCourse = lessonCourseId == courseId ||
              lessonSubject.toLowerCase() == courseTitle.toLowerCase();

          if (matchesCourse) {
            final lessonDate = DateTime.tryParse(lessonMap['date'] ?? '');

            // Skip past lessons if applyToFutureLessons is true
            if (applyToFutureLessons &&
                lessonDate != null &&
                lessonDate.isBefore(today)) {
              lessonsSkipped++;
              updatedLessons.add(lessonMap);
              continue;
            }

            // Calculate new date (shift to the target day of week)
            final newDate =
                _shiftToTargetDay(lessonDate ?? today, newDayOfWeek);

            // Update lesson with new day/time
            lessonMap['date'] = _formatDate(newDate);
            lessonMap['dayOfWeek'] = newDayOfWeek;
            lessonMap['startTime'] =
                '${newStartTime.hour.toString().padLeft(2, '0')}:${newStartTime.minute.toString().padLeft(2, '0')}';
            lessonMap['endTime'] =
                '${newEndTime.hour.toString().padLeft(2, '0')}:${newEndTime.minute.toString().padLeft(2, '0')}';
            lessonMap['durationMinutes'] = _calculateDurationMinutes(
              newStartTime,
              newEndTime,
            );
            lessonMap['rescheduledAt'] = DateTime.now().toIso8601String();
            lessonMap['originalCourseId'] = courseId;

            lessonsUpdated++;
            final lessonId = lessonMap['lessonId'] as String?;
            if (lessonId != null) {
              updatedLessonIds.add(lessonId);
            }
          }

          updatedLessons.add(lessonMap);
        }

        weekMap['lessons'] = updatedLessons;
        updatedWeeklySchedule.add(weekMap);
      }

      // Process dailyLessons structure
      for (final day in dailyLessons) {
        final dayMap = Map<String, dynamic>.from(day as Map<String, dynamic>);
        final lessons =
            List<Map<String, dynamic>>.from(dayMap['lessons'] ?? []);

        final updatedDayLessons = <Map<String, dynamic>>[];

        for (final lesson in lessons) {
          final lessonMap = Map<String, dynamic>.from(lesson);
          final lessonCourseId = lessonMap['courseId'] as String? ?? '';
          final lessonSubject = lessonMap['subject'] as String? ?? '';

          final matchesCourse = lessonCourseId == courseId ||
              lessonSubject.toLowerCase() == courseTitle.toLowerCase();

          if (matchesCourse) {
            final lessonDate = DateTime.tryParse(dayMap['date'] ?? '');

            if (applyToFutureLessons &&
                lessonDate != null &&
                lessonDate.isBefore(today)) {
              lessonsSkipped++;
              updatedDayLessons.add(lessonMap);
              continue;
            }

            // Update times
            lessonMap['startTime'] =
                '${newStartTime.hour.toString().padLeft(2, '0')}:${newStartTime.minute.toString().padLeft(2, '0')}';
            lessonMap['endTime'] =
                '${newEndTime.hour.toString().padLeft(2, '0')}:${newEndTime.minute.toString().padLeft(2, '0')}';
            lessonMap['durationMinutes'] = _calculateDurationMinutes(
              newStartTime,
              newEndTime,
            );
            lessonMap['rescheduledAt'] = DateTime.now().toIso8601String();

            lessonsUpdated++;
          }

          updatedDayLessons.add(lessonMap);
        }

        dayMap['lessons'] = updatedDayLessons;

        // Also update the day's date if needed
        final dayDate = DateTime.tryParse(dayMap['date'] ?? '');
        if (dayDate != null) {
          final newDayDate = _shiftToTargetDay(dayDate, newDayOfWeek);
          dayMap['date'] = _formatDate(newDayDate);
        }

        updatedDailyLessons.add(dayMap);
      }

      // ======================================================================
      // Step 3: Update Firestore with new schedule
      // ======================================================================
      await _firestore
          .collection('timetables')
          .doc(_currentUserId)
          .collection('ai_generated')
          .doc(timetableId)
          .update({
        'weeklySchedule': updatedWeeklySchedule,
        'dailyLessons': updatedDailyLessons,
        'lastRescheduledAt': FieldValue.serverTimestamp(),
        'rescheduleHistory': FieldValue.arrayUnion([
          {
            'courseId': courseId,
            'courseTitle': courseTitle,
            'newDayOfWeek': newDayOfWeek,
            'newStartTime':
                '${newStartTime.hour}:${newStartTime.minute.toString().padLeft(2, '0')}',
            'newEndTime':
                '${newEndTime.hour}:${newEndTime.minute.toString().padLeft(2, '0')}',
            'lessonsUpdated': lessonsUpdated,
            'timestamp': DateTime.now().toIso8601String(),
          }
        ]),
      });

      // ======================================================================
      // Step 4: Update course preference for future generation
      // ======================================================================
      await _firestore
          .collection('course_preferences')
          .doc(_currentUserId)
          .set({
        'coursePreferences': {
          courseId: {
            'preferredDayOfWeek': newDayOfWeek,
            'preferredStartTime':
                '${newStartTime.hour}:${newStartTime.minute.toString().padLeft(2, '0')}',
            'preferredEndTime':
                '${newEndTime.hour}:${newEndTime.minute.toString().padLeft(2, '0')}',
            'updatedAt': FieldValue.serverTimestamp(),
          }
        }
      }, SetOptions(merge: true));

      // ======================================================================
      // Step 5: Update local state
      // ======================================================================
      _updateLocalEventsForCourse(
        courseId: courseId,
        courseTitle: courseTitle,
        newDayOfWeek: newDayOfWeek,
        newStartTime: newStartTime,
        newEndTime: newEndTime,
      );

      Logger.info(
          '📅 Course rescheduled: $lessonsUpdated lessons updated, $lessonsSkipped skipped');

      _setLoading(false);

      return Result.success(CourseRescheduleResult(
        courseId: courseId,
        courseTitle: courseTitle,
        lessonsUpdated: lessonsUpdated,
        lessonsSkipped: lessonsSkipped,
        updatedLessonIds: updatedLessonIds,
        newDayOfWeek: newDayOfWeek,
        newStartTime: newStartTime,
        newEndTime: newEndTime,
      ));
    } catch (e) {
      Logger.error('📅 Error rescheduling course: $e');
      _setLoading(false);
      return Result.error('Failed to reschedule course: $e');
    }
  }

  /// Update local event state for a rescheduled course
  void _updateLocalEventsForCourse({
    required String courseId,
    required String courseTitle,
    required int newDayOfWeek,
    required TimeOfDay newStartTime,
    required TimeOfDay newEndTime,
  }) {
    for (var i = 0; i < _upcomingSessions.length; i++) {
      final event = _upcomingSessions[i];
      final eventCourseId = event['courseId'] as String? ?? '';
      final eventTitle = event['title'] as String? ?? '';
      final eventSubject = event['subject'] as String? ?? '';

      final matchesCourse = eventCourseId == courseId ||
          eventSubject.toLowerCase() == courseTitle.toLowerCase() ||
          eventTitle.toLowerCase().contains(courseTitle.toLowerCase());

      if (matchesCourse) {
        // Update the event with new timing
        final currentStartTime = event['startTime'];
        DateTime? currentDateTime;

        if (currentStartTime is DateTime) {
          currentDateTime = currentStartTime;
        } else if (currentStartTime is String) {
          currentDateTime = DateTime.tryParse(currentStartTime);
        }

        if (currentDateTime != null) {
          final newDate = _shiftToTargetDay(currentDateTime, newDayOfWeek);
          final newStartDateTime = DateTime(
            newDate.year,
            newDate.month,
            newDate.day,
            newStartTime.hour,
            newStartTime.minute,
          );
          final newEndDateTime = DateTime(
            newDate.year,
            newDate.month,
            newDate.day,
            newEndTime.hour,
            newEndTime.minute,
          );

          _upcomingSessions[i] = {
            ...event,
            'startTime': newStartDateTime,
            'endTime': newEndDateTime,
            'dayOfWeek': newDayOfWeek,
            'rescheduled': true,
            'updatedAt': DateTime.now(),
          };
        }
      }
    }

    notifyListeners();
  }

  /// Shift a date to the target day of the week (keeps the same week)
  DateTime _shiftToTargetDay(DateTime date, int targetDayOfWeek) {
    final currentDayOfWeek = date.weekday;
    final daysDifference = targetDayOfWeek - currentDayOfWeek;
    return date.add(Duration(days: daysDifference));
  }

  /// Format date as YYYY-MM-DD
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Calculate duration in minutes between two TimeOfDay values
  int _calculateDurationMinutes(TimeOfDay start, TimeOfDay end) {
    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;
    return endMinutes - startMinutes;
  }

  /// Get day name from weekday number (1=Monday, 7=Sunday)
  String _getDayName(int weekday) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return days[weekday - 1];
  }

  /// Placeholder context for TimeOfDay formatting
  /// In production, this would be passed from the UI
  static const _placeholderContext = _PlaceholderBuildContext();

  /// Get course schedule preference (if any)
  Future<Map<String, dynamic>?> getCoursePreference(String courseId) async {
    if (_currentUserId == null) return null;

    try {
      final doc = await _firestore
          .collection('course_preferences')
          .doc(_currentUserId)
          .get();

      if (!doc.exists) return null;

      final data = doc.data();
      final preferences = data?['coursePreferences'] as Map<String, dynamic>?;

      return preferences?[courseId] as Map<String, dynamic>?;
    } catch (e) {
      Logger.error('Error getting course preference: $e');
      return null;
    }
  }

  /// Get all lessons for a specific course
  Future<List<Map<String, dynamic>>> getCourseLessons(String courseId) async {
    if (_currentUserId == null) return [];

    try {
      final timetableSnapshot = await _firestore
          .collection('timetables')
          .doc(_currentUserId)
          .collection('ai_generated')
          .where('status', isEqualTo: 'active')
          .limit(1)
          .get();

      if (timetableSnapshot.docs.isEmpty) return [];

      final timetableData = timetableSnapshot.docs.first.data();
      final lessons = <Map<String, dynamic>>[];

      // Check weeklySchedule
      final weeklySchedule =
          timetableData['weeklySchedule'] as List<dynamic>? ?? [];
      for (final week in weeklySchedule) {
        final weekLessons =
            (week as Map<String, dynamic>)['lessons'] as List<dynamic>? ?? [];
        for (final lesson in weekLessons) {
          final lessonMap = lesson as Map<String, dynamic>;
          if (lessonMap['courseId'] == courseId) {
            lessons.add(lessonMap);
          }
        }
      }

      // Check dailyLessons
      final dailyLessons =
          timetableData['dailyLessons'] as List<dynamic>? ?? [];
      for (final day in dailyLessons) {
        final dayLessons =
            (day as Map<String, dynamic>)['lessons'] as List<dynamic>? ?? [];
        for (final lesson in dayLessons) {
          final lessonMap = lesson as Map<String, dynamic>;
          if (lessonMap['courseId'] == courseId) {
            lessons.add(lessonMap);
          }
        }
      }

      return lessons;
    } catch (e) {
      Logger.error('Error getting course lessons: $e');
      return [];
    }
  }

  // ==========================================================================
  // MASTERED CONTENT MANAGEMENT
  // Delete or archive content that user has fully mastered
  // ==========================================================================

  /// Get all mastered subjects/courses for the user
  ///
  /// Returns courses with accuracy >= 85% (mastery threshold)
  Future<List<MasteredContentInfo>> getMasteredContent() async {
    if (_currentUserId == null) return [];

    try {
      final masteredContent = <MasteredContentInfo>[];

      // Check adaptation history for mastered topics
      final adaptationDoc = await _firestore
          .collection('timetable_adaptations')
          .doc(_currentUserId)
          .get();

      if (adaptationDoc.exists) {
        final patterns =
            adaptationDoc.data()?['patterns'] as Map<String, dynamic>? ?? {};
        final subjectPerformance =
            patterns['subjectPerformance'] as Map<String, dynamic>? ?? {};

        for (final entry in subjectPerformance.entries) {
          final accuracy = (entry.value as num?)?.toDouble() ?? 0.0;
          if (accuracy >= 0.85) {
            masteredContent.add(MasteredContentInfo(
              id: entry.key,
              title: entry.key,
              type: MasteredContentType.subject,
              accuracy: accuracy,
              lastReviewedAt: DateTime.now(),
            ));
          }
        }
      }

      // Also check flashcard-level mastery
      final flashcardsSnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      // Group flashcards by subject and calculate mastery
      final subjectStats = <String, _SubjectStats>{};

      for (final doc in flashcardsSnapshot.docs) {
        final data = doc.data();
        final subjectId = data['subjectId'] as String? ?? '';
        final subjectName = data['subject'] as String? ?? 'Unknown';
        final attemptsCount = data['attemptsCount'] as int? ?? 0;
        final correctCount = data['correctCount'] as int? ?? 0;
        final confidence = data['confidence'] as int? ?? 3;

        if (subjectId.isNotEmpty) {
          subjectStats.putIfAbsent(
            subjectId,
            () => _SubjectStats(subjectId: subjectId, subjectName: subjectName),
          );
          subjectStats[subjectId]!.totalAttempts += attemptsCount;
          subjectStats[subjectId]!.totalCorrect += correctCount;
          subjectStats[subjectId]!.totalCards++;
          subjectStats[subjectId]!.totalConfidence += confidence;
        }
      }

      // Add subjects with mastery >= 85%
      for (final stats in subjectStats.values) {
        if (stats.totalAttempts > 0) {
          final accuracy = stats.totalCorrect / stats.totalAttempts;
          final avgConfidence = stats.totalConfidence / stats.totalCards;

          // Mastered if accuracy >= 85% AND average confidence >= 4
          if (accuracy >= 0.85 && avgConfidence >= 4) {
            // Check if not already in list
            final exists = masteredContent.any(
                (m) => m.id == stats.subjectId || m.title == stats.subjectName);
            if (!exists) {
              masteredContent.add(MasteredContentInfo(
                id: stats.subjectId,
                title: stats.subjectName,
                type: MasteredContentType.subject,
                accuracy: accuracy,
                cardCount: stats.totalCards,
                avgConfidence: avgConfidence,
                lastReviewedAt: DateTime.now(),
              ));
            }
          }
        }
      }

      Logger.info(
          '📚 Found ${masteredContent.length} mastered subjects/topics');
      return masteredContent;
    } catch (e) {
      Logger.error('Error getting mastered content: $e');
      return [];
    }
  }

  /// Archive mastered content (removes from active study but keeps data)
  ///
  /// This marks the content as "archived" so it won't appear in:
  /// - Daily timetable
  /// - Flashcard queues
  /// - Study recommendations
  ///
  /// The data is preserved for analytics and can be restored if needed.
  Future<Result<bool>> archiveMasteredContent({
    required String contentId,
    required MasteredContentType contentType,
    String? contentTitle,
  }) async {
    if (_currentUserId == null) {
      return Result.error('User ID not set');
    }

    try {
      Logger.info(
          '📦 Archiving mastered content: $contentId (${contentType.name})');

      final batch = _firestore.batch();

      if (contentType == MasteredContentType.subject) {
        // Archive subject
        final subjectRef = _firestore.collection('subjects').doc(contentId);
        batch.update(subjectRef, {
          'status': 'archived',
          'archivedAt': FieldValue.serverTimestamp(),
          'archivedReason': 'mastered',
          'masteredAt': FieldValue.serverTimestamp(),
        });

        // Archive associated flashcards
        final flashcardsSnapshot = await _firestore
            .collection('flashcards')
            .where('userId', isEqualTo: _currentUserId)
            .where('subjectId', isEqualTo: contentId)
            .get();

        for (final doc in flashcardsSnapshot.docs) {
          batch.update(doc.reference, {
            'status': 'archived',
            'archivedAt': FieldValue.serverTimestamp(),
          });
        }
      } else if (contentType == MasteredContentType.course) {
        // Archive course and its lessons
        final courseRef = _firestore.collection('courses').doc(contentId);
        batch.update(courseRef, {
          'status': 'archived',
          'archivedAt': FieldValue.serverTimestamp(),
          'archivedReason': 'mastered',
          'masteredAt': FieldValue.serverTimestamp(),
        });

        // Archive lessons
        final lessonsSnapshot = await _firestore
            .collection('lessons')
            .where('courseId', isEqualTo: contentId)
            .get();

        for (final doc in lessonsSnapshot.docs) {
          batch.update(doc.reference, {
            'status': 'archived',
            'archivedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      // Record in archive history
      batch.set(
        _firestore
            .collection('archive_history')
            .doc(_currentUserId)
            .collection('archived')
            .doc(),
        {
          'contentId': contentId,
          'contentType': contentType.name,
          'contentTitle': contentTitle,
          'archivedAt': FieldValue.serverTimestamp(),
          'reason': 'mastered',
          'userId': _currentUserId,
        },
      );

      await batch.commit();

      Logger.info('✅ Successfully archived mastered content: $contentId');
      return Result.success(true);
    } catch (e) {
      Logger.error('Error archiving mastered content: $e');
      return Result.error('Failed to archive: $e');
    }
  }

  /// Permanently delete mastered content
  ///
  /// WARNING: This permanently removes the content and cannot be undone.
  /// Only use when user explicitly confirms deletion.
  Future<Result<bool>> deleteMasteredContent({
    required String contentId,
    required MasteredContentType contentType,
    String? contentTitle,
  }) async {
    if (_currentUserId == null) {
      return Result.error('User ID not set');
    }

    try {
      Logger.info(
          '🗑️ Deleting mastered content: $contentId (${contentType.name})');

      final batch = _firestore.batch();

      if (contentType == MasteredContentType.subject) {
        // Delete subject
        batch.delete(_firestore.collection('subjects').doc(contentId));

        // Delete associated flashcards
        final flashcardsSnapshot = await _firestore
            .collection('flashcards')
            .where('userId', isEqualTo: _currentUserId)
            .where('subjectId', isEqualTo: contentId)
            .get();

        for (final doc in flashcardsSnapshot.docs) {
          batch.delete(doc.reference);
        }
      } else if (contentType == MasteredContentType.course) {
        // Delete course
        batch.delete(_firestore.collection('courses').doc(contentId));

        // Delete lessons
        final lessonsSnapshot = await _firestore
            .collection('lessons')
            .where('courseId', isEqualTo: contentId)
            .get();

        for (final doc in lessonsSnapshot.docs) {
          batch.delete(doc.reference);
        }

        // Delete associated flashcards
        final flashcardsSnapshot = await _firestore
            .collection('flashcards')
            .where('userId', isEqualTo: _currentUserId)
            .where('courseId', isEqualTo: contentId)
            .get();

        for (final doc in flashcardsSnapshot.docs) {
          batch.delete(doc.reference);
        }
      }

      // Record deletion in history (for analytics)
      batch.set(
        _firestore
            .collection('deletion_history')
            .doc(_currentUserId)
            .collection('deleted')
            .doc(),
        {
          'contentId': contentId,
          'contentType': contentType.name,
          'contentTitle': contentTitle,
          'deletedAt': FieldValue.serverTimestamp(),
          'reason': 'mastered_and_deleted',
          'userId': _currentUserId,
        },
      );

      await batch.commit();

      Logger.info('✅ Successfully deleted mastered content: $contentId');
      return Result.success(true);
    } catch (e) {
      Logger.error('Error deleting mastered content: $e');
      return Result.error('Failed to delete: $e');
    }
  }

  /// Restore archived content back to active study
  Future<Result<bool>> restoreArchivedContent({
    required String contentId,
    required MasteredContentType contentType,
  }) async {
    if (_currentUserId == null) {
      return Result.error('User ID not set');
    }

    try {
      Logger.info('♻️ Restoring archived content: $contentId');

      final batch = _firestore.batch();

      if (contentType == MasteredContentType.subject) {
        batch.update(_firestore.collection('subjects').doc(contentId), {
          'status': 'active',
          'archivedAt': FieldValue.delete(),
          'archivedReason': FieldValue.delete(),
          'restoredAt': FieldValue.serverTimestamp(),
        });

        // Restore flashcards
        final flashcardsSnapshot = await _firestore
            .collection('flashcards')
            .where('userId', isEqualTo: _currentUserId)
            .where('subjectId', isEqualTo: contentId)
            .get();

        for (final doc in flashcardsSnapshot.docs) {
          batch.update(doc.reference, {
            'status': 'active',
            'archivedAt': FieldValue.delete(),
          });
        }
      } else if (contentType == MasteredContentType.course) {
        batch.update(_firestore.collection('courses').doc(contentId), {
          'status': 'active',
          'archivedAt': FieldValue.delete(),
          'archivedReason': FieldValue.delete(),
          'restoredAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      Logger.info('✅ Successfully restored content: $contentId');
      return Result.success(true);
    } catch (e) {
      Logger.error('Error restoring content: $e');
      return Result.error('Failed to restore: $e');
    }
  }
}

/// Helper class for tracking subject statistics
class _SubjectStats {
  final String subjectId;
  final String subjectName;
  int totalAttempts = 0;
  int totalCorrect = 0;
  int totalCards = 0;
  int totalConfidence = 0;

  _SubjectStats({required this.subjectId, required this.subjectName});
}

/// Type of mastered content
enum MasteredContentType {
  subject,
  course,
  lesson,
  topic,
}

/// Information about mastered content
class MasteredContentInfo {
  final String id;
  final String title;
  final MasteredContentType type;
  final double accuracy;
  final int? cardCount;
  final double? avgConfidence;
  final DateTime? lastReviewedAt;

  const MasteredContentInfo({
    required this.id,
    required this.title,
    required this.type,
    required this.accuracy,
    this.cardCount,
    this.avgConfidence,
    this.lastReviewedAt,
  });

  String get accuracyPercent => '${(accuracy * 100).toInt()}%';

  String get summary {
    final buffer = StringBuffer('$title - $accuracyPercent mastery');
    if (cardCount != null) {
      buffer.write(' ($cardCount cards)');
    }
    return buffer.toString();
  }
}

/// Result of course rescheduling operation
class CourseRescheduleResult {
  final String courseId;
  final String courseTitle;
  final int lessonsUpdated;
  final int lessonsSkipped;
  final List<String> updatedLessonIds;
  final int newDayOfWeek;
  final TimeOfDay newStartTime;
  final TimeOfDay newEndTime;

  const CourseRescheduleResult({
    required this.courseId,
    required this.courseTitle,
    required this.lessonsUpdated,
    required this.lessonsSkipped,
    required this.updatedLessonIds,
    required this.newDayOfWeek,
    required this.newStartTime,
    required this.newEndTime,
  });

  String get dayName {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return days[newDayOfWeek - 1];
  }

  String get summary =>
      'Moved "$courseTitle" to $dayName: $lessonsUpdated lessons updated';
}

/// Placeholder BuildContext for TimeOfDay formatting
class _PlaceholderBuildContext implements BuildContext {
  const _PlaceholderBuildContext();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
