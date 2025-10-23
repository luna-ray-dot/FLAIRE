import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/error_tracking_service.dart';

/// Enhanced analytics service for tracking user behavior and app events
class EnhancedAnalyticsService {
  static final EnhancedAnalyticsService _instance =
      EnhancedAnalyticsService._internal();
  factory EnhancedAnalyticsService() => _instance;
  EnhancedAnalyticsService._internal();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ErrorTrackingService _errorTracking = ErrorTrackingService();

  // User property keys
  static const String _userLevelProperty = 'user_level';
  static const String _subscriptionTierProperty = 'subscription_tier';
  static const String _totalDecksProperty = 'total_decks_completed';
  static const String _totalAchievementsProperty = 'total_achievements';
  static const String _studyStreakProperty = 'study_streak_days';
  static const String _preferredStudyTimeProperty = 'preferred_study_time';

  /// Initialize analytics and set up user properties
  Future<void> initialize() async {
    try {
      await _analytics.setAnalyticsCollectionEnabled(true);

      // Set default user properties
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await _setUserProperties(user.uid);
      }
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'EnhancedAnalyticsService initialization',
        category: 'analytics',
      );
    }
  }

  /// Set user ID for analytics
  Future<void> setUserId(String userId) async {
    try {
      await _analytics.setUserId(id: userId);
      await _setUserProperties(userId);
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Failed to set user ID');
    }
  }

  /// Update user properties from Firestore
  Future<void> _setUserProperties(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return;

      final data = userDoc.data()!;

      await _analytics.setUserProperty(
        name: _userLevelProperty,
        value: (data['level'] ?? 1).toString(),
      );

      await _analytics.setUserProperty(
        name: _subscriptionTierProperty,
        value: data['subscriptionTier'] ?? 'free',
      );

      await _analytics.setUserProperty(
        name: _totalDecksProperty,
        value: (data['decksCompleted'] ?? 0).toString(),
      );

      await _analytics.setUserProperty(
        name: _totalAchievementsProperty,
        value: (data['achievementsUnlocked']?.length ?? 0).toString(),
      );

      await _analytics.setUserProperty(
        name: _studyStreakProperty,
        value: (data['studyStreak'] ?? 0).toString(),
      );

      await _analytics.setUserProperty(
        name: _preferredStudyTimeProperty,
        value: data['preferredStudyTime'] ?? 'not_set',
      );
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e,
          stackTrace: stack,
          context: 'Failed to set user properties');
    }
  }

  // ============================================================================
  // AUTHENTICATION EVENTS
  // ============================================================================

  /// Track user sign up
  Future<void> trackSignUp(String method) async {
    try {
      await _analytics.logSignUp(signUpMethod: method);
      await _logCustomEvent('user_signup', {
        'method': method,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: sign up');
    }
  }

  /// Track user login
  Future<void> trackLogin(String method) async {
    try {
      await _analytics.logLogin(loginMethod: method);
      await _logCustomEvent('user_login', {
        'method': method,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: login');
    }
  }

  // ============================================================================
  // SUBSCRIPTION EVENTS
  // ============================================================================

  /// Track subscription purchase (KEY CONVERSION EVENT)
  Future<void> trackSubscriptionPurchased({
    required String tier,
    required String billingPeriod,
    required double price,
    required String currency,
  }) async {
    try {
      // Standard Firebase event
      await _analytics.logPurchase(
        currency: currency,
        value: price,
        items: [
          AnalyticsEventItem(
            itemId: tier,
            itemName: 'Subscription - $tier',
            itemCategory: 'subscription',
            price: price,
          ),
        ],
      );

      // Custom event with detailed tracking
      await _logCustomEvent('subscription_purchased', {
        'tier': tier,
        'billing_period': billingPeriod,
        'price': price,
        'currency': currency,
        'timestamp': DateTime.now().toIso8601String(),
      });

      // Update user property
      await _analytics.setUserProperty(
        name: _subscriptionTierProperty,
        value: tier,
      );
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e,
          stackTrace: stack,
          context: 'Analytics: subscription purchase');
    }
  }

  /// Track subscription cancellation
  Future<void> trackSubscriptionCancelled(String tier) async {
    try {
      await _logCustomEvent('subscription_cancelled', {
        'tier': tier,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e,
          stackTrace: stack,
          context: 'Analytics: subscription cancellation');
    }
  }

  /// Track subscription renewal
  Future<void> trackSubscriptionRenewed(String tier, double price) async {
    try {
      await _logCustomEvent('subscription_renewed', {
        'tier': tier,
        'price': price,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e,
          stackTrace: stack,
          context: 'Analytics: subscription renewal');
    }
  }

  // ============================================================================
  // STUDY SESSION EVENTS
  // ============================================================================

  /// Track flashcard deck started
  Future<void> trackDeckStarted(
      String deckId, String deckName, int cardCount) async {
    try {
      await _logCustomEvent('deck_started', {
        'deck_id': deckId,
        'deck_name': deckName,
        'card_count': cardCount,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: deck started');
    }
  }

  /// Track flashcard deck completed (KEY CONVERSION EVENT)
  Future<void> trackDeckCompleted({
    required String deckId,
    required String deckName,
    required int cardCount,
    required int correctCards,
    required Duration studyDuration,
    required double accuracy,
  }) async {
    try {
      await _analytics.logLevelEnd(
        levelName: deckName,
      );

      await _logCustomEvent('deck_completed', {
        'deck_id': deckId,
        'deck_name': deckName,
        'card_count': cardCount,
        'correct_cards': correctCards,
        'accuracy': accuracy,
        'study_duration_seconds': studyDuration.inSeconds,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: deck completed');
    }
  }

  /// Track study session completed
  Future<void> trackStudySessionCompleted({
    required Duration duration,
    required int cardsReviewed,
    required double averageAccuracy,
  }) async {
    try {
      await _logCustomEvent('study_session_completed', {
        'duration_minutes': duration.inMinutes,
        'cards_reviewed': cardsReviewed,
        'average_accuracy': averageAccuracy,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: study session');
    }
  }

  // ============================================================================
  // ACHIEVEMENT EVENTS
  // ============================================================================

  /// Track achievement unlocked (KEY CONVERSION EVENT)
  Future<void> trackAchievementUnlocked({
    required String achievementId,
    required String achievementName,
    required String category,
    required int pointsEarned,
  }) async {
    try {
      await _analytics.logUnlockAchievement(id: achievementId);

      await _logCustomEvent('achievement_unlocked', {
        'achievement_id': achievementId,
        'achievement_name': achievementName,
        'category': category,
        'points_earned': pointsEarned,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: achievement');
    }
  }

  /// Track level up
  Future<void> trackLevelUp(int newLevel, int pointsEarned) async {
    try {
      await _analytics.logLevelUp(level: newLevel);

      await _logCustomEvent('level_up', {
        'new_level': newLevel,
        'points_earned': pointsEarned,
        'timestamp': DateTime.now().toIso8601String(),
      });

      await _analytics.setUserProperty(
        name: _userLevelProperty,
        value: newLevel.toString(),
      );
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: level up');
    }
  }

  // ============================================================================
  // BATTLE SYSTEM EVENTS
  // ============================================================================

  /// Track battle started
  Future<void> trackBattleStarted(String battleType, String opponentId) async {
    try {
      await _logCustomEvent('battle_started', {
        'battle_type': battleType,
        'opponent_id': opponentId,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: battle started');
    }
  }

  /// Track battle won (KEY CONVERSION EVENT)
  Future<void> trackBattleWon({
    required String battleType,
    required String opponentId,
    required int pointsEarned,
    required Duration battleDuration,
  }) async {
    try {
      await _logCustomEvent('battle_won', {
        'battle_type': battleType,
        'opponent_id': opponentId,
        'points_earned': pointsEarned,
        'battle_duration_seconds': battleDuration.inSeconds,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: battle won');
    }
  }

  /// Track battle lost
  Future<void> trackBattleLost(String battleType, String opponentId) async {
    try {
      await _logCustomEvent('battle_lost', {
        'battle_type': battleType,
        'opponent_id': opponentId,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: battle lost');
    }
  }

  // ============================================================================
  // EXAM EVENTS
  // ============================================================================

  /// Track exam started
  Future<void> trackExamStarted(
      String examId, String examName, int questionCount) async {
    try {
      await _analytics.logLevelStart(levelName: examName);

      await _logCustomEvent('exam_started', {
        'exam_id': examId,
        'exam_name': examName,
        'question_count': questionCount,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: exam started');
    }
  }

  /// Track exam completed (KEY CONVERSION EVENT)
  Future<void> trackExamCompleted({
    required String examId,
    required String examName,
    required int questionCount,
    required int correctAnswers,
    required double score,
    required Duration examDuration,
  }) async {
    try {
      await _analytics.logLevelEnd(
        levelName: examName,
      );

      await _logCustomEvent('exam_completed', {
        'exam_id': examId,
        'exam_name': examName,
        'question_count': questionCount,
        'correct_answers': correctAnswers,
        'score': score,
        'exam_duration_seconds': examDuration.inSeconds,
        'passed': score >= 70,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: exam completed');
    }
  }

  // ============================================================================
  // AI TUTOR EVENTS
  // ============================================================================

  /// Track AI chat started
  Future<void> trackAiChatStarted(String subject) async {
    try {
      await _logCustomEvent('ai_chat_started', {
        'subject': subject,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: AI chat started');
    }
  }

  /// Track AI message sent
  Future<void> trackAiMessageSent({
    required String messageType,
    required int messageLength,
    required bool hasImage,
  }) async {
    try {
      await _logCustomEvent('ai_message_sent', {
        'message_type': messageType,
        'message_length': messageLength,
        'has_image': hasImage,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: AI message');
    }
  }

  /// Track AI voice interaction
  Future<void> trackAiVoiceInteraction({
    required Duration duration,
    required bool wasSuccessful,
  }) async {
    try {
      await _logCustomEvent('ai_voice_interaction', {
        'duration_seconds': duration.inSeconds,
        'was_successful': wasSuccessful,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e,
          stackTrace: stack,
          context: 'Analytics: AI voice interaction');
    }
  }

  // ============================================================================
  // ENGAGEMENT EVENTS
  // ============================================================================

  /// Track screen view
  Future<void> trackScreenView(String screenName, String screenClass) async {
    try {
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenClass,
      );
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: screen view');
    }
  }

  /// Track share event
  Future<void> trackShare(String contentType, String itemId) async {
    try {
      await _analytics.logShare(
        contentType: contentType,
        itemId: itemId,
        method: 'app_share',
      );
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: share');
    }
  }

  /// Track search
  Future<void> trackSearch(String searchTerm) async {
    try {
      await _analytics.logSearch(searchTerm: searchTerm);
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: search');
    }
  }

  // ============================================================================
  // RETENTION EVENTS
  // ============================================================================

  /// Track daily login streak
  Future<void> trackDailyStreak(int streakDays) async {
    try {
      await _logCustomEvent('daily_streak', {
        'streak_days': streakDays,
        'timestamp': DateTime.now().toIso8601String(),
      });

      await _analytics.setUserProperty(
        name: _studyStreakProperty,
        value: streakDays.toString(),
      );
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: daily streak');
    }
  }

  /// Track onboarding completion
  Future<void> trackOnboardingCompleted(int stepCount) async {
    try {
      await _analytics.logTutorialComplete();

      await _logCustomEvent('onboarding_completed', {
        'step_count': stepCount,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: onboarding');
    }
  }

  /// Track app opened
  Future<void> trackAppOpened() async {
    try {
      await _analytics.logAppOpen();
    } catch (e, stack) {
      _errorTracking.recordError(
          error: e, stackTrace: stack, context: 'Analytics: app opened');
    }
  }

  // ============================================================================
  // UTILITY METHODS
  // ============================================================================

  /// Log custom event with automatic error handling
  Future<void> _logCustomEvent(
      String eventName, Map<String, Object> parameters) async {
    try {
      await _analytics.logEvent(
        name: eventName,
        parameters: parameters,
      );

      // Also log to Firestore for custom analytics queries
      await _firestore.collection('analytics_events').add({
        'event_name': eventName,
        'parameters': parameters,
        'user_id': FirebaseAuth.instance.currentUser?.uid,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e, stack) {
      _errorTracking.recordError(
        error: e,
        stackTrace: stack,
        context: 'Analytics: custom event - $eventName',
        category: 'analytics',
      );
    }
  }

  /// Get analytics instance for custom usage
  FirebaseAnalytics get analytics => _analytics;
}
