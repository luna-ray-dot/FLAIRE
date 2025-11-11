import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/services/service_registry.dart';
import '../utils/logger.dart';
import '../services/analytics_service.dart';

/// Dashboard card type
enum DashboardCardType {
  masteryOverview,
  subjectXP,
  weakSpotAlert,
  battleSuggestion,
  friendActivity,
  groupActivity,
  studySession,
  xpDecayWarning,
}

/// Dashboard card priority
enum CardPriority {
  critical, // XP decay, urgent weak spots
  high, // Battle suggestions, study sessions
  medium, // Friend activity, group updates
  low, // General stats
}

/// 🆕 Dashboard card data model
class DashboardCard {
  final String id;
  final DashboardCardType type;
  final CardPriority priority;
  final String title;
  final String subtitle;
  final Map<String, dynamic> data;
  final DateTime timestamp;
  final bool isActionable;
  final String? actionText;
  final String? actionRoute;

  DashboardCard({
    required this.id,
    required this.type,
    required this.priority,
    required this.title,
    required this.subtitle,
    required this.data,
    required this.timestamp,
    this.isActionable = false,
    this.actionText,
    this.actionRoute,
  });
}

/// 🆕 Mastery snapshot for real-time tracking
class MasterySnapshot {
  final Map<String, double> subjectMastery; // subject -> mastery 0.0-1.0
  final Map<String, int> subjectXP;
  final Map<String, int> subjectLevels;
  final double overallMastery;
  final List<String> improvingSubjects;
  final List<String> decliningSubjects;
  final DateTime timestamp;

  MasterySnapshot({
    required this.subjectMastery,
    required this.subjectXP,
    required this.subjectLevels,
    required this.overallMastery,
    required this.improvingSubjects,
    required this.decliningSubjects,
    required this.timestamp,
  });
}

/// 🆕 Weak spot alert data
class WeakSpotAlert {
  final String subject;
  final String topic;
  final double masteryLevel;
  final int daysSinceReview;
  final String urgency; // 'critical', 'high', 'medium'
  final bool hasDecayed;

  WeakSpotAlert({
    required this.subject,
    required this.topic,
    required this.masteryLevel,
    required this.daysSinceReview,
    required this.urgency,
    this.hasDecayed = false,
  });
}

/// 🆕 Battle suggestion based on weak spots
class BattleSuggestion {
  final String subject;
  final String reason;
  final List<String> targetTopics;
  final String battleMode;
  final int estimatedXP;
  final double masteryImpact;

  BattleSuggestion({
    required this.subject,
    required this.reason,
    required this.targetTopics,
    required this.battleMode,
    required this.estimatedXP,
    required this.masteryImpact,
  });
}

/// Dashboard 2.0 Service - Aggregates data from all systems
class Dashboard2Service implements Disposable {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AnalyticsService _analytics = AnalyticsService();

  Dashboard2Service();

  /// Get complete dashboard data for user
  Future<Map<String, dynamic>> getDashboardData(String userId) async {
    debugPrint('Dashboard2Service: Fetching dashboard data for $userId');

    // Track dashboard load
    _analytics.logEvent(
      eventName: 'dashboard_loaded',
      parameters: {
        'user_id': userId,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );

    try {
      // Aggregate data from all systems in parallel
      final results = await Future.wait([
        _getMasterySnapshot(userId),
        _getWeakSpotAlerts(userId),
        _getBattleSuggestions(userId),
        _getFriendActivityFeed(userId),
        _getGroupActivity(userId),
        _getUpcomingStudySessions(userId),
        _getXPDecayWarnings(userId),
      ]);

      return {
        'masterySnapshot': results[0],
        'weakSpotAlerts': results[1],
        'battleSuggestions': results[2],
        'friendActivity': results[3],
        'groupActivity': results[4],
        'studySessions': results[5],
        'xpDecayWarnings': results[6],
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      Logger.error('Dashboard2Service: Error loading dashboard data: $e');
      _analytics.logEvent(
        eventName: 'dashboard_load_error',
        parameters: {
          'user_id': userId,
          'error': e.toString(),
        },
      );
      rethrow;
    }
  }

  /// Get real-time mastery snapshot
  Future<MasterySnapshot> _getMasterySnapshot(String userId) async {
    debugPrint('Dashboard2Service: Getting mastery snapshot');

    // Get user data
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      return MasterySnapshot(
        subjectMastery: {},
        subjectXP: {},
        subjectLevels: {},
        overallMastery: 0.0,
        improvingSubjects: [],
        decliningSubjects: [],
        timestamp: DateTime.now(),
      );
    }

    final userData = userDoc.data()!;
    final subjectXP = Map<String, int>.from(userData['subjectXP'] ?? {});
    final subjectLevels =
        Map<String, int>.from(userData['subjectLevels'] ?? {});

    // Calculate mastery for each subject from spaced repetition data
    final subjectMastery = <String, double>{};
    for (final subject in subjectXP.keys) {
      // This would query spaced repetition data
      // For now, estimate from XP: mastery = min(XP / 5000, 1.0)
      subjectMastery[subject] = (subjectXP[subject]! / 5000.0).clamp(0.0, 1.0);
    }

    // Calculate overall mastery
    final overallMastery = subjectMastery.isEmpty
        ? 0.0
        : subjectMastery.values.reduce((a, b) => a + b) / subjectMastery.length;

    // Detect improving/declining subjects
    // This would compare with historical data
    final improvingSubjects = <String>[];
    final decliningSubjects = <String>[];

    return MasterySnapshot(
      subjectMastery: subjectMastery,
      subjectXP: subjectXP,
      subjectLevels: subjectLevels,
      overallMastery: overallMastery,
      improvingSubjects: improvingSubjects,
      decliningSubjects: decliningSubjects,
      timestamp: DateTime.now(),
    );
  }

  /// Get weak spot alerts
  Future<List<WeakSpotAlert>> _getWeakSpotAlerts(String userId) async {
    debugPrint('Dashboard2Service: Getting weak spot alerts');

    // Query spaced repetition data for low mastery items
    final weakSpots = <WeakSpotAlert>[];

    // This would query Firestore for spaced repetition items
    // where mastery < 0.5 and sort by lastReviewed

    // Example weak spots
    weakSpots.add(WeakSpotAlert(
      subject: 'Mathematics',
      topic: 'Calculus - Integration by Parts',
      masteryLevel: 0.35,
      daysSinceReview: 8,
      urgency: 'critical',
      hasDecayed: true,
    ));

    return weakSpots;
  }

  /// Get AI-powered battle suggestions based on weak spots
  Future<List<BattleSuggestion>> _getBattleSuggestions(String userId) async {
    debugPrint('Dashboard2Service: Getting battle suggestions');

    final suggestions = <BattleSuggestion>[];

    // Get weak spots
    final weakSpots = await _getWeakSpotAlerts(userId);

    // Generate battle suggestions for weak spots
    for (final weakSpot in weakSpots) {
      if (weakSpot.urgency == 'critical' || weakSpot.urgency == 'high') {
        suggestions.add(BattleSuggestion(
          subject: weakSpot.subject,
          reason: 'Address weak spot: ${weakSpot.topic}',
          targetTopics: [weakSpot.topic],
          battleMode: 'accuracyDuel', // Quality-based for weak spots
          estimatedXP: 100,
          masteryImpact: 0.15,
        ));
      }
    }

    return suggestions;
  }

  /// Get friend activity feed
  Future<List<Map<String, dynamic>>> _getFriendActivityFeed(
      String userId) async {
    debugPrint('Dashboard2Service: Getting friend activity feed');

    // Query friend activities from last 7 days
    final activities = <Map<String, dynamic>>[];

    // This would query Firestore for friend activities
    activities.add({
      'id': 'act1',
      'type': 'battle_won',
      'friendId': 'friend123',
      'friendUsername': 'MathWhiz23',
      'description': 'won a battle in Physics',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2)),
      'xpEarned': 250,
    });

    activities.add({
      'id': 'act2',
      'type': 'study_session',
      'friendId': 'friend456',
      'friendUsername': 'PhysicsGenius',
      'description': 'completed a study session',
      'timestamp': DateTime.now().subtract(const Duration(hours: 5)),
      'subject': 'Mathematics',
    });

    return activities;
  }

  /// Get group activity updates
  Future<List<Map<String, dynamic>>> _getGroupActivity(String userId) async {
    debugPrint('Dashboard2Service: Getting group activity');

    final activities = <Map<String, dynamic>>[];

    // Query groups user is member of
    // Get recent activities from each group

    activities.add({
      'id': 'grp1',
      'groupId': 'group123',
      'groupName': 'Calculus Study Group',
      'type': 'material_uploaded',
      'description': 'New material: Integration Techniques',
      'timestamp': DateTime.now().subtract(const Duration(hours: 3)),
      'uploadedBy': 'user789',
    });

    activities.add({
      'id': 'grp2',
      'groupId': 'group123',
      'groupName': 'Calculus Study Group',
      'type': 'session_scheduled',
      'description': 'Study session scheduled for tomorrow',
      'timestamp': DateTime.now().subtract(const Duration(hours: 1)),
      'scheduledFor': DateTime.now().add(const Duration(days: 1)),
    });

    return activities;
  }

  /// Get upcoming study sessions
  Future<List<Map<String, dynamic>>> _getUpcomingStudySessions(
      String userId) async {
    debugPrint('Dashboard2Service: Getting upcoming study sessions');

    final sessions = <Map<String, dynamic>>[];

    // Query scheduled study sessions where user is participant
    // Filter for next 7 days

    sessions.add({
      'id': 'session1',
      'groupId': 'group123',
      'groupName': 'Calculus Study Group',
      'subject': 'Mathematics',
      'topic': 'Integration Techniques',
      'scheduledAt': DateTime.now().add(const Duration(days: 1, hours: 14)),
      'durationMinutes': 60,
      'participantCount': 5,
    });

    return sessions;
  }

  /// Get XP decay warnings
  Future<List<Map<String, dynamic>>> _getXPDecayWarnings(String userId) async {
    debugPrint('Dashboard2Service: Getting XP decay warnings');

    final warnings = <Map<String, dynamic>>[];

    // Check for subjects with:
    // - No activity in 7+ days (imminent decay)
    // - Declining mastery
    // - Failed exams recently

    warnings.add({
      'subject': 'Physics',
      'reason': 'No activity in 8 days',
      'decayAmount': -50, // -5% decay imminent
      'urgency': 'high',
      'recommendation': 'Complete a study session or battle',
    });

    return warnings;
  }

  /// Generate dashboard cards from data
  List<DashboardCard> generateDashboardCards(
      Map<String, dynamic> dashboardData) {
    debugPrint('Dashboard2Service: Generating dashboard cards');

    final cards = <DashboardCard>[];

    // 1. Mastery Overview Card
    final masterySnapshot = dashboardData['masterySnapshot'] as MasterySnapshot;
    cards.add(DashboardCard(
      id: 'mastery_overview',
      type: DashboardCardType.masteryOverview,
      priority: CardPriority.medium,
      title: 'Overall Mastery',
      subtitle: '${(masterySnapshot.overallMastery * 100).toStringAsFixed(1)}%',
      data: {
        'overallMastery': masterySnapshot.overallMastery,
        'subjectMastery': masterySnapshot.subjectMastery,
        'improvingSubjects': masterySnapshot.improvingSubjects,
        'decliningSubjects': masterySnapshot.decliningSubjects,
      },
      timestamp: masterySnapshot.timestamp,
    ));

    // 2. Subject XP Cards
    for (final entry in masterySnapshot.subjectXP.entries) {
      cards.add(DashboardCard(
        id: 'xp_${entry.key}',
        type: DashboardCardType.subjectXP,
        priority: CardPriority.low,
        title: entry.key,
        subtitle:
            '${entry.value} XP · Level ${masterySnapshot.subjectLevels[entry.key] ?? 1}',
        data: {
          'subject': entry.key,
          'xp': entry.value,
          'level': masterySnapshot.subjectLevels[entry.key] ?? 1,
          'mastery': masterySnapshot.subjectMastery[entry.key] ?? 0.0,
        },
        timestamp: DateTime.now(),
      ));
    }

    // 3. Weak Spot Alert Cards
    final weakSpots = dashboardData['weakSpotAlerts'] as List<WeakSpotAlert>;
    for (final weakSpot in weakSpots) {
      cards.add(DashboardCard(
        id: 'weak_${weakSpot.subject}_${weakSpot.topic}',
        type: DashboardCardType.weakSpotAlert,
        priority: weakSpot.urgency == 'critical'
            ? CardPriority.critical
            : CardPriority.high,
        title: '⚠️ Weak Spot Alert',
        subtitle: '${weakSpot.subject}: ${weakSpot.topic}',
        data: {
          'subject': weakSpot.subject,
          'topic': weakSpot.topic,
          'masteryLevel': weakSpot.masteryLevel,
          'daysSinceReview': weakSpot.daysSinceReview,
          'urgency': weakSpot.urgency,
        },
        timestamp: DateTime.now(),
        isActionable: true,
        actionText: 'Review Now',
        actionRoute: '/study/${weakSpot.subject}/${weakSpot.topic}',
      ));
    }

    // 4. Battle Suggestion Cards
    final battleSuggestions =
        dashboardData['battleSuggestions'] as List<BattleSuggestion>;
    for (final suggestion in battleSuggestions) {
      cards.add(DashboardCard(
        id: 'battle_${suggestion.subject}',
        type: DashboardCardType.battleSuggestion,
        priority: CardPriority.high,
        title: '⚔️ Battle Suggested',
        subtitle: suggestion.reason,
        data: {
          'subject': suggestion.subject,
          'targetTopics': suggestion.targetTopics,
          'battleMode': suggestion.battleMode,
          'estimatedXP': suggestion.estimatedXP,
          'masteryImpact': suggestion.masteryImpact,
        },
        timestamp: DateTime.now(),
        isActionable: true,
        actionText: 'Start Battle',
        actionRoute: '/battle/create/${suggestion.subject}',
      ));
    }

    // 5. XP Decay Warning Cards
    final xpWarnings =
        dashboardData['xpDecayWarnings'] as List<Map<String, dynamic>>;
    for (final warning in xpWarnings) {
      cards.add(DashboardCard(
        id: 'decay_${warning['subject']}',
        type: DashboardCardType.xpDecayWarning,
        priority: CardPriority.critical,
        title: '⏰ XP Decay Warning',
        subtitle: '${warning['subject']}: ${warning['reason']}',
        data: warning,
        timestamp: DateTime.now(),
        isActionable: true,
        actionText: warning['recommendation'],
        actionRoute: '/study/${warning['subject']}',
      ));
    }

    // Sort by priority
    cards.sort((a, b) => a.priority.index.compareTo(b.priority.index));

    return cards;
  }

  /// Stream dashboard updates in real-time
  Stream<Map<String, dynamic>> streamDashboardData(String userId) {
    debugPrint('Dashboard2Service: Streaming dashboard data');

    // Return a stream that updates when user data changes
    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .asyncMap((_) => getDashboardData(userId));
  }

  @override
  void dispose() {
    debugPrint('Dashboard2Service: Disposed');
  }
}
