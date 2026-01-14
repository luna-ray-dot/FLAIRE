import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/services/service_registry.dart';
import '../utils/logger.dart';
import '../services/analytics_service.dart';
import '../services/network_service.dart';

/// 🆕 Cache entry with timestamp for TTL
class _CacheEntry {
  final Map<String, dynamic> data;
  final DateTime timestamp;

  _CacheEntry({
    required this.data,
    required this.timestamp,
  });
}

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

  // Fail fast on bad networks (e.g., DNS failures) so the UI can render.
  static const Duration _sectionTimeout = Duration(seconds: 2);

  // Many dashboard widgets load independently via Dashboard2Service. Cache those
  // results too, so they render instantly on poor networks/offline.
  static const Duration _featureCacheDuration = Duration(minutes: 5);
  final Map<String, _CacheEntry> _featureCache = {};

  // 🆕 CACHE WITH TTL FOR FASTER LOADING
  final Map<String, _CacheEntry> _cache = {};
  static const Duration _cacheDuration =
      Duration(seconds: 30); // ⚡ OPTIMIZED: 30s instead of 3min

  Dashboard2Service();

  /// Clear cache (call when data changes)
  void clearCache([String? userId]) {
    if (userId != null) {
      _cache.removeWhere((key, _) => key.startsWith('dashboard_$userId'));
      Logger.info('🗑️ Cleared cache for user: $userId');
    } else {
      _cache.clear();
      Logger.info('🗑️ Cleared all dashboard cache');
    }
  }

  /// Clear expired cache entries
  void _clearExpiredCache() {
    final now = DateTime.now();
    _cache.removeWhere((_, entry) {
      return now.difference(entry.timestamp) > _cacheDuration;
    });
  }

  /// Get complete dashboard data for user
  Future<Map<String, dynamic>> getDashboardData(String userId) async {
    debugPrint('Dashboard2Service: Fetching dashboard data for $userId');

    final cacheKey = 'dashboard_$userId';

    // Clear expired cache first
    _clearExpiredCache();

    // Check cache
    if (_cache.containsKey(cacheKey)) {
      final entry = _cache[cacheKey]!;
      final age = DateTime.now().difference(entry.timestamp);

      if (age < _cacheDuration) {
        Logger.info(
            '📦 Returning cached dashboard data (age: ${age.inSeconds}s)');
        _analytics.logEvent(
          eventName: 'dashboard_cache_hit',
          parameters: {
            'user_id': userId,
            'cache_age_seconds': age.inSeconds,
          },
        );
        return entry.data;
      }
    }

    // If we can already tell we're offline, skip Firestore.
    // This avoids long gRPC reconnection loops when DNS is broken.
    if (!NetworkService().isOnline) {
      // Prefer showing the last cached value (even if its TTL has expired)
      // so the dashboard feels instant while offline.
      final cachedEntry = _cache[cacheKey];
      if (cachedEntry != null) {
        final age = DateTime.now().difference(cachedEntry.timestamp);
        Logger.info(
            '📴 Offline detected: returning cached dashboard data (age: ${age.inSeconds}s)');
        _analytics.logEvent(
          eventName: 'dashboard_offline_cache_shown',
          parameters: {
            'user_id': userId,
            'cache_age_seconds': age.inSeconds,
          },
        );
        return cachedEntry.data;
      }

      Logger.info('📴 Offline detected: returning default dashboard data');
      return {
        'masterySnapshot': _getDefaultMasterySnapshot(),
        'weakSpotAlerts': <WeakSpotAlert>[],
        'battleSuggestions': <BattleSuggestion>[],
        'friendActivity': <Map<String, dynamic>>[],
        'groupActivity': <Map<String, dynamic>>[],
        'studySessions': <Map<String, dynamic>>[],
        'xpDecayWarnings': <Map<String, dynamic>>[],
        'timestamp': DateTime.now().toIso8601String(),
        'error': 'Offline. Showing default values.',
      };
    }

    // Load fresh data
    Logger.info('🔄 Loading fresh dashboard data');

    // Track dashboard load
    _analytics.logEvent(
      eventName: 'dashboard_loaded',
      parameters: {
        'user_id': userId,
        'timestamp': DateTime.now().toIso8601String(),
        'cache_miss': true,
      },
    );

    try {
      // Aggregate data from all systems in parallel with error handling
      final results = await Future.wait([
        _withTimeout(_getMasterySnapshot(userId), _getDefaultMasterySnapshot)
            .catchError((e) {
          Logger.error('Error loading mastery snapshot: $e');
          return _getDefaultMasterySnapshot();
        }),
        _withTimeout(_getWeakSpotAlerts(userId), () => <WeakSpotAlert>[])
            .catchError((e) {
          Logger.error('Error loading weak spot alerts: $e');
          return <WeakSpotAlert>[];
        }),
        _withTimeout(_getBattleSuggestions(userId), () => <BattleSuggestion>[])
            .catchError((e) {
          Logger.error('Error loading battle suggestions: $e');
          return <BattleSuggestion>[];
        }),
        _withTimeout(
                _getFriendActivityFeed(userId), () => <Map<String, dynamic>>[])
            .catchError((e) {
          Logger.error('Error loading friend activity: $e');
          return <Map<String, dynamic>>[];
        }),
        _withTimeout(_getGroupActivity(userId), () => <Map<String, dynamic>>[])
            .catchError((e) {
          Logger.error('Error loading group activity: $e');
          return <Map<String, dynamic>>[];
        }),
        _withTimeout(_getUpcomingStudySessions(userId),
            () => <Map<String, dynamic>>[]).catchError((e) {
          Logger.error('Error loading study sessions: $e');
          return <Map<String, dynamic>>[];
        }),
        _withTimeout(
                _getXPDecayWarnings(userId), () => <Map<String, dynamic>>[])
            .catchError((e) {
          Logger.error('Error loading XP decay warnings: $e');
          return <Map<String, dynamic>>[];
        }),
      ]);

      final data = {
        'masterySnapshot': results[0],
        'weakSpotAlerts': results[1],
        'battleSuggestions': results[2],
        'friendActivity': results[3],
        'groupActivity': results[4],
        'studySessions': results[5],
        'xpDecayWarnings': results[6],
        'timestamp': DateTime.now().toIso8601String(),
      };

      // Cache the result
      _cache[cacheKey] = _CacheEntry(
        data: data,
        timestamp: DateTime.now(),
      );

      return data;
    } catch (e, stackTrace) {
      Logger.error('Dashboard2Service: Error loading dashboard data: $e');
      Logger.error('Stack trace: $stackTrace');
      _analytics.logEvent(
        eventName: 'dashboard_load_error',
        parameters: {
          'user_id': userId,
          'error': e.toString(),
        },
      );

      // ✅ FIX: Return default data instead of rethrowing
      // This prevents the dashboard from showing error screen
      return {
        'masterySnapshot': _getDefaultMasterySnapshot(),
        'weakSpotAlerts': <WeakSpotAlert>[],
        'battleSuggestions': <BattleSuggestion>[],
        'friendActivity': <Map<String, dynamic>>[],
        'groupActivity': <Map<String, dynamic>>[],
        'studySessions': <Map<String, dynamic>>[],
        'xpDecayWarnings': <Map<String, dynamic>>[],
        'timestamp': DateTime.now().toIso8601String(),
        'error': 'Some data could not be loaded. Using default values.',
      };
    }
  }

  Future<T> _withTimeout<T>(Future<T> future, T Function() fallback) async {
    try {
      return await future.timeout(_sectionTimeout);
    } catch (_) {
      return fallback();
    }
  }

  void _clearExpiredFeatureCache() {
    final now = DateTime.now();
    _featureCache.removeWhere((_, entry) {
      return now.difference(entry.timestamp) > _featureCacheDuration;
    });
  }

  T? _getFeatureCache<T>(String key) {
    final entry = _featureCache[key];
    if (entry == null) return null;
    return entry.data['value'] as T?;
  }

  void _setFeatureCache<T>(String key, T value) {
    _featureCache[key] = _CacheEntry(
      data: {'value': value},
      timestamp: DateTime.now(),
    );
  }

  /// Default mastery snapshot for fallback when data fails to load
  MasterySnapshot _getDefaultMasterySnapshot() {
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

  /// Get real-time mastery snapshot with comprehensive Firebase data
  Future<MasterySnapshot> _getMasterySnapshot(String userId) async {
    debugPrint('Dashboard2Service: Getting mastery snapshot');

    try {
      // Get user data
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        Logger.warning(
            'User document not found for $userId, returning default snapshot');
        return _getDefaultMasterySnapshot();
      }

      final userData = userDoc.data();
      if (userData == null || userData.isEmpty) {
        Logger.warning(
            'User data is empty for $userId, returning default snapshot');
        return _getDefaultMasterySnapshot();
      }

      final subjectXP = Map<String, int>.from(userData['subjectXP'] ?? {});
      final subjectLevels =
          Map<String, int>.from(userData['subjectLevels'] ?? {});

      // Calculate mastery for each subject from spaced repetition data
      final subjectMastery = <String, double>{};

      // ⚡ OPTIMIZATION: Limit to top 5 subjects
      final topSubjects = subjectXP.keys.take(5).toList();

      for (final subject in topSubjects) {
        // Query spaced repetition data for this subject
        final srQuery = await _firestore
            .collection('users')
            .doc(userId)
            .collection('spaced_repetition')
            .where('subject', isEqualTo: subject)
            .limit(10) // ⚡ OPTIMIZATION: Sample only 10 cards per subject
            .get();

        if (srQuery.docs.isNotEmpty) {
          // Calculate average mastery from spaced repetition cards
          double totalMastery = 0;
          for (final doc in srQuery.docs) {
            final data = doc.data();
            totalMastery += (data['masteryLevel'] as num?)?.toDouble() ?? 0.0;
          }
          subjectMastery[subject] = totalMastery / srQuery.docs.length;
        } else {
          // Fallback: estimate from XP
          subjectMastery[subject] =
              (subjectXP[subject]! / 5000.0).clamp(0.0, 1.0);
        }
      }

      // Calculate overall mastery
      final overallMastery = subjectMastery.isEmpty
          ? 0.0
          : subjectMastery.values.reduce((a, b) => a + b) /
              subjectMastery.length;

      // Detect improving/declining subjects from historical data
      final improvingSubjects = <String>[];
      final decliningSubjects = <String>[];

      // Query mastery history (last 7 days vs previous 7 days)
      final twoWeeksAgo = DateTime.now().subtract(const Duration(days: 14));
      final oneWeekAgo = DateTime.now().subtract(const Duration(days: 7));

      final historyQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('mastery_history')
          .where('timestamp', isGreaterThan: Timestamp.fromDate(twoWeeksAgo))
          .orderBy('timestamp')
          .get();

      if (historyQuery.docs.isNotEmpty) {
        // Group by subject and calculate trends
        final subjectHistory = <String, List<Map<String, dynamic>>>{};

        for (final doc in historyQuery.docs) {
          final data = doc.data();
          final subject = data['subject'] as String?;
          if (subject != null) {
            subjectHistory.putIfAbsent(subject, () => []);
            subjectHistory[subject]!.add({
              'mastery': (data['mastery'] as num?)?.toDouble() ?? 0.0,
              'timestamp': (data['timestamp'] as Timestamp).toDate(),
            });
          }
        }

        for (final entry in subjectHistory.entries) {
          final subject = entry.key;
          final history = entry.value;

          // Calculate average for each week
          final lastWeek = history
              .where((h) => (h['timestamp'] as DateTime).isAfter(oneWeekAgo))
              .toList();
          final previousWeek = history
              .where((h) =>
                  (h['timestamp'] as DateTime).isBefore(oneWeekAgo) &&
                  (h['timestamp'] as DateTime).isAfter(twoWeeksAgo))
              .toList();

          if (lastWeek.isNotEmpty && previousWeek.isNotEmpty) {
            final lastWeekAvg = lastWeek
                    .map((h) => h['mastery'] as double)
                    .reduce((a, b) => a + b) /
                lastWeek.length;
            final prevWeekAvg = previousWeek
                    .map((h) => h['mastery'] as double)
                    .reduce((a, b) => a + b) /
                previousWeek.length;

            if (lastWeekAvg > prevWeekAvg + 0.05) {
              improvingSubjects.add(subject);
            } else if (lastWeekAvg < prevWeekAvg - 0.05) {
              decliningSubjects.add(subject);
            }
          }
        }
      }

      return MasterySnapshot(
        subjectMastery: subjectMastery,
        subjectXP: subjectXP,
        subjectLevels: subjectLevels,
        overallMastery: overallMastery,
        improvingSubjects: improvingSubjects,
        decliningSubjects: decliningSubjects,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error getting mastery snapshot: $e');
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
  }

  /// Get weak spot alerts from real spaced repetition data
  Future<List<WeakSpotAlert>> _getWeakSpotAlerts(String userId) async {
    debugPrint('Dashboard2Service: Getting weak spot alerts');

    final weakSpots = <WeakSpotAlert>[];

    try {
      // Query spaced repetition items with low mastery
      final spacedRepQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('spaced_repetition')
          .where('masteryLevel', isLessThan: 0.5)
          .orderBy('masteryLevel')
          .limit(5) // ⚡ OPTIMIZATION: Reduced from 10 to 5
          .get();

      for (final doc in spacedRepQuery.docs) {
        final data = doc.data();
        final lastReviewed = (data['lastReviewed'] as Timestamp?)?.toDate();
        final daysSinceReview = lastReviewed != null
            ? DateTime.now().difference(lastReviewed).inDays
            : 30;

        final masteryLevel = (data['masteryLevel'] as num?)?.toDouble() ?? 0.0;

        // Determine urgency based on mastery and days since review
        String urgency;
        if (masteryLevel < 0.25 || daysSinceReview > 14) {
          urgency = 'critical';
        } else if (masteryLevel < 0.4 || daysSinceReview > 7) {
          urgency = 'high';
        } else {
          urgency = 'medium';
        }

        weakSpots.add(WeakSpotAlert(
          subject: data['subject'] ?? 'General',
          topic: data['topic'] ?? data['cardTitle'] ?? 'Unknown Topic',
          masteryLevel: masteryLevel,
          daysSinceReview: daysSinceReview,
          urgency: urgency,
          hasDecayed: daysSinceReview > 7,
        ));
      }

      // Also check flashcard_progress for additional weak spots
      final flashcardQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcard_progress')
          .where('accuracy', isLessThan: 0.5)
          .orderBy('accuracy')
          .limit(5)
          .get();

      for (final doc in flashcardQuery.docs) {
        final data = doc.data();
        final accuracy = (data['accuracy'] as num?)?.toDouble() ?? 0.0;
        final lastStudied = (data['lastStudied'] as Timestamp?)?.toDate();
        final daysSinceStudy = lastStudied != null
            ? DateTime.now().difference(lastStudied).inDays
            : 30;

        // Avoid duplicates
        final existingSpot = weakSpots.firstWhere(
          (ws) => ws.topic == (data['topic'] ?? data['deckName']),
          orElse: () => WeakSpotAlert(
            subject: '',
            topic: '',
            masteryLevel: 0,
            daysSinceReview: 0,
            urgency: '',
          ),
        );

        if (existingSpot.topic.isEmpty) {
          weakSpots.add(WeakSpotAlert(
            subject: data['subject'] ?? 'General',
            topic: data['topic'] ?? data['deckName'] ?? 'Unknown Topic',
            masteryLevel: accuracy,
            daysSinceReview: daysSinceStudy,
            urgency: accuracy < 0.3 ? 'critical' : 'high',
            hasDecayed: daysSinceStudy > 7,
          ));
        }
      }
    } catch (e) {
      Logger.error('Error fetching weak spots: $e');
      // Return empty list on error - no fake data
    }

    return weakSpots;
  }

  /// Get AI-powered battle suggestions based on weak spots
  Future<List<BattleSuggestion>> _getBattleSuggestions(String userId) async {
    debugPrint('Dashboard2Service: Getting battle suggestions');

    final suggestions = <BattleSuggestion>[];

    try {
      // Get weak spots
      final weakSpots = await _getWeakSpotAlerts(userId);

      // Generate battle suggestions for weak spots
      for (final weakSpot in weakSpots) {
        if (weakSpot.urgency == 'critical' || weakSpot.urgency == 'high') {
          // Calculate estimated XP based on topic difficulty
          final estimatedXP = weakSpot.masteryLevel < 0.3 ? 150 : 100;

          suggestions.add(BattleSuggestion(
            subject: weakSpot.subject,
            reason: 'Improve weak spot: ${weakSpot.topic}',
            targetTopics: [weakSpot.topic],
            battleMode: 'accuracyDuel', // Quality-based for weak spots
            estimatedXP: estimatedXP,
            masteryImpact: 0.15 + (0.1 * (1 - weakSpot.masteryLevel)),
          ));
        }
      }

      // Also suggest battles based on friends' recent activity
      final friendBattles = await _firestore
          .collection('battles')
          .where('participants', arrayContains: userId)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      // Get subjects user hasn't battled in recently
      final battledSubjects =
          friendBattles.docs.map((d) => d.data()['subject'] as String?).toSet();

      // Query user's subjects
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      if (userData != null) {
        final subjectXP = Map<String, int>.from(userData['subjectXP'] ?? {});

        for (final subject in subjectXP.keys) {
          if (!battledSubjects.contains(subject) && suggestions.length < 5) {
            suggestions.add(BattleSuggestion(
              subject: subject,
              reason: 'Practice $subject with a battle',
              targetTopics: [],
              battleMode: 'speedRace',
              estimatedXP: 100,
              masteryImpact: 0.1,
            ));
          }
        }
      }
    } catch (e) {
      Logger.error('Error fetching battle suggestions: $e');
    }

    return suggestions.take(5).toList();
  }

  /// Get friend activity feed from Firebase
  Future<List<Map<String, dynamic>>> _getFriendActivityFeed(
      String userId) async {
    debugPrint('Dashboard2Service: Getting friend activity feed');

    final activities = <Map<String, dynamic>>[];

    try {
      // First get user's friends list
      final friendsQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('friends')
          .where('status', isEqualTo: 'accepted')
          .limit(50)
          .get();

      if (friendsQuery.docs.isEmpty) {
        return activities;
      }

      final friendIds = friendsQuery.docs.map((d) => d.id).toList();

      // Query activity feed for friends (last 7 days)
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));

      final activityQuery = await _firestore
          .collection('activity_feed')
          .where('userId', whereIn: friendIds.take(10).toList())
          .where('timestamp', isGreaterThan: Timestamp.fromDate(sevenDaysAgo))
          .orderBy('timestamp', descending: true)
          .limit(20)
          .get();

      for (final doc in activityQuery.docs) {
        final data = doc.data();

        // Get friend's display name
        final friendId = data['userId'] as String;
        final friendDoc =
            await _firestore.collection('users').doc(friendId).get();
        final friendName = friendDoc.data()?['displayName'] ??
            friendDoc.data()?['username'] ??
            'Friend';

        activities.add({
          'id': doc.id,
          'type': data['type'] ?? 'activity',
          'friendId': friendId,
          'friendUsername': friendName,
          'description': data['description'] ?? _getActivityDescription(data),
          'timestamp':
              (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
          'xpEarned': data['xpEarned'] ?? 0,
          'subject': data['subject'],
          'metadata': data['metadata'],
        });
      }

      // If no activity feed collection, check battles
      if (activities.isEmpty) {
        final battleQuery = await _firestore
            .collection('battles')
            .where('participants',
                arrayContainsAny: friendIds.take(10).toList())
            .where('status', isEqualTo: 'completed')
            .orderBy('completedAt', descending: true)
            .limit(10)
            .get();

        for (final doc in battleQuery.docs) {
          final data = doc.data();
          final winnerId = data['winnerId'] as String?;

          if (winnerId != null && friendIds.contains(winnerId)) {
            final friendDoc =
                await _firestore.collection('users').doc(winnerId).get();
            final friendName = friendDoc.data()?['displayName'] ??
                friendDoc.data()?['username'] ??
                'Friend';

            activities.add({
              'id': doc.id,
              'type': 'battle_won',
              'friendId': winnerId,
              'friendUsername': friendName,
              'description':
                  'won a battle in ${data['subject'] ?? 'a subject'}',
              'timestamp': (data['completedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              'xpEarned': data['winnerXP'] ?? 100,
              'subject': data['subject'],
            });
          }
        }
      }
    } catch (e) {
      Logger.error('Error fetching friend activity: $e');
    }

    return activities;
  }

  /// Helper to generate activity description
  String _getActivityDescription(Map<String, dynamic> data) {
    final type = data['type'] as String? ?? '';
    final subject = data['subject'] as String? ?? '';

    switch (type) {
      case 'battle_won':
        return 'won a battle${subject.isNotEmpty ? ' in $subject' : ''}';
      case 'battle_lost':
        return 'competed in a battle${subject.isNotEmpty ? ' in $subject' : ''}';
      case 'study_session':
        return 'completed a study session${subject.isNotEmpty ? ' in $subject' : ''}';
      case 'level_up':
        return 'leveled up${subject.isNotEmpty ? ' in $subject' : ''}!';
      case 'achievement':
        return 'earned an achievement';
      case 'streak':
        return 'extended their study streak';
      default:
        return 'was active';
    }
  }

  /// Get group activity updates from Firebase
  Future<List<Map<String, dynamic>>> _getGroupActivity(String userId) async {
    debugPrint('Dashboard2Service: Getting group activity');

    final activities = <Map<String, dynamic>>[];

    try {
      // Query groups user is a member of
      final groupsQuery = await _firestore
          .collection('groups')
          .where('members', arrayContains: userId)
          .limit(10)
          .get();

      if (groupsQuery.docs.isEmpty) {
        return activities;
      }

      final groupIds = groupsQuery.docs.map((d) => d.id).toList();
      final groupNames = <String, String>{};
      for (final doc in groupsQuery.docs) {
        groupNames[doc.id] = doc.data()['name'] ?? 'Study Group';
      }

      // Query recent group activities (last 7 days)
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));

      for (final groupId in groupIds.take(5)) {
        // Check for new materials
        final materialsQuery = await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('materials')
            .where('uploadedAt',
                isGreaterThan: Timestamp.fromDate(sevenDaysAgo))
            .orderBy('uploadedAt', descending: true)
            .limit(3)
            .get();

        for (final doc in materialsQuery.docs) {
          final data = doc.data();
          activities.add({
            'id': doc.id,
            'groupId': groupId,
            'groupName': groupNames[groupId],
            'type': 'material_uploaded',
            'description': 'New material: ${data['title'] ?? 'Untitled'}',
            'timestamp':
                (data['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
            'uploadedBy': data['uploadedBy'],
          });
        }

        // Check for scheduled sessions
        final sessionsQuery = await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('study_sessions')
            .where('scheduledAt',
                isGreaterThan: Timestamp.fromDate(DateTime.now()))
            .orderBy('scheduledAt')
            .limit(3)
            .get();

        for (final doc in sessionsQuery.docs) {
          final data = doc.data();
          activities.add({
            'id': doc.id,
            'groupId': groupId,
            'groupName': groupNames[groupId],
            'type': 'session_scheduled',
            'description':
                'Study session: ${data['topic'] ?? data['subject'] ?? 'General'}',
            'timestamp':
                (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
            'scheduledFor': (data['scheduledAt'] as Timestamp?)?.toDate(),
          });
        }

        // Check for group messages/announcements
        final announcementsQuery = await _firestore
            .collection('groups')
            .doc(groupId)
            .collection('announcements')
            .where('createdAt', isGreaterThan: Timestamp.fromDate(sevenDaysAgo))
            .orderBy('createdAt', descending: true)
            .limit(2)
            .get();

        for (final doc in announcementsQuery.docs) {
          final data = doc.data();
          activities.add({
            'id': doc.id,
            'groupId': groupId,
            'groupName': groupNames[groupId],
            'type': 'announcement',
            'description': data['title'] ?? 'New announcement',
            'timestamp':
                (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          });
        }
      }

      // Sort by timestamp
      activities.sort((a, b) =>
          (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime));
    } catch (e) {
      Logger.error('Error fetching group activity: $e');
    }

    return activities.take(10).toList();
  }

  /// Get upcoming study sessions from Firebase
  Future<List<Map<String, dynamic>>> _getUpcomingStudySessions(
      String userId) async {
    debugPrint('Dashboard2Service: Getting upcoming study sessions');

    final sessions = <Map<String, dynamic>>[];

    try {
      // Query user's personal scheduled sessions
      final personalSessionsQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('scheduled_sessions')
          .where('scheduledAt',
              isGreaterThan: Timestamp.fromDate(DateTime.now()))
          .where('scheduledAt',
              isLessThan: Timestamp.fromDate(
                  DateTime.now().add(const Duration(days: 7))))
          .orderBy('scheduledAt')
          .limit(5)
          .get();

      for (final doc in personalSessionsQuery.docs) {
        final data = doc.data();
        sessions.add({
          'id': doc.id,
          'type': 'personal',
          'subject': data['subject'] ?? 'General',
          'topic': data['topic'] ?? data['title'] ?? 'Study Session',
          'scheduledAt': (data['scheduledAt'] as Timestamp?)?.toDate(),
          'durationMinutes': data['durationMinutes'] ?? 30,
          'isRecurring': data['isRecurring'] ?? false,
        });
      }

      // Query group sessions
      final groupsQuery = await _firestore
          .collection('groups')
          .where('members', arrayContains: userId)
          .limit(10)
          .get();

      for (final groupDoc in groupsQuery.docs) {
        final groupData = groupDoc.data();

        final groupSessionsQuery = await _firestore
            .collection('groups')
            .doc(groupDoc.id)
            .collection('study_sessions')
            .where('scheduledAt',
                isGreaterThan: Timestamp.fromDate(DateTime.now()))
            .where('scheduledAt',
                isLessThan: Timestamp.fromDate(
                    DateTime.now().add(const Duration(days: 7))))
            .orderBy('scheduledAt')
            .limit(3)
            .get();

        for (final doc in groupSessionsQuery.docs) {
          final data = doc.data();
          final participants = data['participants'] as List<dynamic>? ?? [];

          sessions.add({
            'id': doc.id,
            'type': 'group',
            'groupId': groupDoc.id,
            'groupName': groupData['name'] ?? 'Study Group',
            'subject': data['subject'] ?? 'General',
            'topic': data['topic'] ?? data['title'] ?? 'Group Study',
            'scheduledAt': (data['scheduledAt'] as Timestamp?)?.toDate(),
            'durationMinutes': data['durationMinutes'] ?? 60,
            'participantCount': participants.length,
            'hostId': data['hostId'],
          });
        }
      }

      // Sort by scheduled time
      sessions.sort((a, b) {
        final aTime = a['scheduledAt'] as DateTime?;
        final bTime = b['scheduledAt'] as DateTime?;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return aTime.compareTo(bTime);
      });
    } catch (e) {
      Logger.error('Error fetching study sessions: $e');
    }

    return sessions.take(10).toList();
  }

  /// Get XP decay warnings based on real activity data
  Future<List<Map<String, dynamic>>> _getXPDecayWarnings(String userId) async {
    debugPrint('Dashboard2Service: Getting XP decay warnings');

    final warnings = <Map<String, dynamic>>[];

    try {
      // Get user's subject data
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return warnings;

      final userData = userDoc.data()!;
      final subjectXP = Map<String, int>.from(userData['subjectXP'] ?? {});
      final lastActivityBySubject =
          Map<String, dynamic>.from(userData['lastActivityBySubject'] ?? {});

      // XP decay threshold: 7 days of inactivity
      const decayThresholdDays = 7;
      const criticalThresholdDays = 14;

      for (final subject in subjectXP.keys) {
        final lastActivityData = lastActivityBySubject[subject];
        DateTime? lastActivity;

        if (lastActivityData is Timestamp) {
          lastActivity = lastActivityData.toDate();
        } else if (lastActivityData is String) {
          lastActivity = DateTime.tryParse(lastActivityData);
        }

        if (lastActivity == null) {
          // Check spaced repetition for last activity
          final srQuery = await _firestore
              .collection('users')
              .doc(userId)
              .collection('spaced_repetition')
              .where('subject', isEqualTo: subject)
              .orderBy('lastReviewed', descending: true)
              .limit(1)
              .get();

          if (srQuery.docs.isNotEmpty) {
            final srData = srQuery.docs.first.data();
            lastActivity = (srData['lastReviewed'] as Timestamp?)?.toDate();
          }
        }

        if (lastActivity != null) {
          final daysSinceActivity =
              DateTime.now().difference(lastActivity).inDays;

          if (daysSinceActivity >= decayThresholdDays) {
            // Calculate decay amount (5% per week after threshold)
            final weeksOverdue =
                (daysSinceActivity - decayThresholdDays) ~/ 7 + 1;
            final decayPercentage = weeksOverdue * 5;
            final xpAmount = subjectXP[subject] ?? 0;
            final decayAmount = (xpAmount * decayPercentage / 100).round();

            final urgency = daysSinceActivity >= criticalThresholdDays
                ? 'critical'
                : 'high';

            warnings.add({
              'subject': subject,
              'reason': 'No activity in $daysSinceActivity days',
              'daysSinceActivity': daysSinceActivity,
              'decayAmount': -decayAmount,
              'decayPercentage': decayPercentage,
              'urgency': urgency,
              'recommendation': urgency == 'critical'
                  ? 'Study now to prevent XP loss!'
                  : 'Complete a study session or battle',
              'currentXP': xpAmount,
              'lastActivity': lastActivity.toIso8601String(),
            });
          }
        } else {
          // No activity record found - show warning for subjects with XP
          final xpAmount = subjectXP[subject] ?? 0;
          if (xpAmount > 0) {
            warnings.add({
              'subject': subject,
              'reason': 'No recent activity tracked',
              'daysSinceActivity': 30,
              'decayAmount': -(xpAmount * 0.1).round(),
              'decayPercentage': 10,
              'urgency': 'high',
              'recommendation': 'Start a study session to track progress',
              'currentXP': xpAmount,
            });
          }
        }
      }

      // Sort by urgency (critical first)
      warnings.sort((a, b) {
        if (a['urgency'] == 'critical' && b['urgency'] != 'critical') return -1;
        if (b['urgency'] == 'critical' && a['urgency'] != 'critical') return 1;
        return (b['daysSinceActivity'] as int)
            .compareTo(a['daysSinceActivity'] as int);
      });
    } catch (e) {
      Logger.error('Error fetching XP decay warnings: $e');
    }

    return warnings.take(5).toList();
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

  // ==========================================================================
  // A+ FEATURES: DAILY GOALS, HEATMAP, STREAKS, LEAGUES
  // ==========================================================================

  /// Get daily study goals and progress (Duolingo-style)
  Future<DailyGoalsData> getDailyGoals(String userId) async {
    final cacheKey = 'daily_goals_$userId';
    _clearExpiredFeatureCache();
    final cached = _getFeatureCache<DailyGoalsData>(cacheKey);

    if (!NetworkService().isOnline) {
      return cached ?? DailyGoalsData.empty();
    }

    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get()
          .timeout(_sectionTimeout);
      final userData = userDoc.data() ?? {};

      // Get user's daily goal settings
      final dailyCardGoal = userData['dailyCardGoal'] as int? ?? 50;
      final dailyXPGoal = userData['dailyXPGoal'] as int? ?? 100;
      final dailyTimeGoalMinutes =
          userData['dailyTimeGoalMinutes'] as int? ?? 30;

      // Get today's progress
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);

      // Query flashcard reviews for today
      final reviewsQuery = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('lastReviewedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .get()
          .timeout(_sectionTimeout);

      final cardsReviewedToday = reviewsQuery.docs.length;

      // Query XP earned today
      final xpQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('xp_history')
          .where('timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .get()
          .timeout(_sectionTimeout);

      int xpEarnedToday = 0;
      for (final doc in xpQuery.docs) {
        xpEarnedToday += (doc.data()['amount'] as int?) ?? 0;
      }

      // Query study time today
      final sessionsQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .get()
          .timeout(_sectionTimeout);

      int studyMinutesToday = 0;
      for (final doc in sessionsQuery.docs) {
        studyMinutesToday += (doc.data()['durationMinutes'] as int?) ?? 0;
      }

      // Get due cards count from FSRS
      final dueCardsQuery = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate',
              isLessThanOrEqualTo: Timestamp.fromDate(DateTime.now()))
          .get()
          .timeout(_sectionTimeout);

      final dueCardsCount = dueCardsQuery.docs.length;

      // Get new cards count
      final newCardsQuery = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('state', isEqualTo: 0) // FSRSState.newCard
          .get()
          .timeout(_sectionTimeout);

      final newCardsCount = newCardsQuery.docs.length;

      final result = DailyGoalsData(
        dailyCardGoal: dailyCardGoal,
        dailyXPGoal: dailyXPGoal,
        dailyTimeGoalMinutes: dailyTimeGoalMinutes,
        cardsReviewedToday: cardsReviewedToday,
        xpEarnedToday: xpEarnedToday,
        studyMinutesToday: studyMinutesToday,
        dueCardsCount: dueCardsCount,
        newCardsCount: newCardsCount,
        isCardGoalMet: cardsReviewedToday >= dailyCardGoal,
        isXPGoalMet: xpEarnedToday >= dailyXPGoal,
        isTimeGoalMet: studyMinutesToday >= dailyTimeGoalMinutes,
        cardProgress: (cardsReviewedToday / dailyCardGoal).clamp(0.0, 1.0),
        xpProgress: (xpEarnedToday / dailyXPGoal).clamp(0.0, 1.0),
        timeProgress:
            (studyMinutesToday / dailyTimeGoalMinutes).clamp(0.0, 1.0),
      );

      _setFeatureCache(cacheKey, result);
      return result;
    } catch (e) {
      Logger.error('Error getting daily goals: $e');
      return cached ?? DailyGoalsData.empty();
    }
  }

  /// Get heatmap calendar data (GitHub-style contribution graph)
  Future<HeatmapCalendarData> getHeatmapData(String userId,
      {int days = 365}) async {
    final cacheKey = 'heatmap_$userId';
    _clearExpiredFeatureCache();
    final cached = _getFeatureCache<HeatmapCalendarData>(cacheKey);

    if (!NetworkService().isOnline) {
      return cached ?? HeatmapCalendarData.empty();
    }

    try {
      final endDate = DateTime.now();
      final startDate = endDate.subtract(Duration(days: days));

      // Query all study activity in date range
      final activityQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('daily_activity')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .orderBy('date')
          .get()
          .timeout(_sectionTimeout);

      final activityMap = <DateTime, DayActivity>{};

      for (final doc in activityQuery.docs) {
        final data = doc.data();
        final date = (data['date'] as Timestamp).toDate();
        final dateKey = DateTime(date.year, date.month, date.day);

        activityMap[dateKey] = DayActivity(
          date: dateKey,
          cardsReviewed: data['cardsReviewed'] as int? ?? 0,
          xpEarned: data['xpEarned'] as int? ?? 0,
          studyMinutes: data['studyMinutes'] as int? ?? 0,
          battlesWon: data['battlesWon'] as int? ?? 0,
          streakMaintained: data['streakMaintained'] as bool? ?? false,
        );
      }

      // Calculate intensity levels (0-4 like GitHub)
      final intensityMap = <DateTime, int>{};
      int maxActivity = 1;

      for (final entry in activityMap.entries) {
        final activity = entry.value;
        final total = activity.cardsReviewed + (activity.xpEarned ~/ 10);
        if (total > maxActivity) maxActivity = total;
      }

      for (final entry in activityMap.entries) {
        final activity = entry.value;
        final total = activity.cardsReviewed + (activity.xpEarned ~/ 10);
        intensityMap[entry.key] =
            ((total / maxActivity) * 4).round().clamp(0, 4);
      }

      // Calculate current streak
      int currentStreak = 0;
      var checkDate = DateTime.now();
      checkDate = DateTime(checkDate.year, checkDate.month, checkDate.day);

      while (activityMap.containsKey(checkDate) &&
          activityMap[checkDate]!.cardsReviewed > 0) {
        currentStreak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }

      // Calculate longest streak
      int longestStreak = 0;
      int tempStreak = 0;
      final sortedDates = activityMap.keys.toList()..sort();

      for (int i = 0; i < sortedDates.length; i++) {
        if (activityMap[sortedDates[i]]!.cardsReviewed > 0) {
          tempStreak++;
          if (tempStreak > longestStreak) longestStreak = tempStreak;
        } else {
          tempStreak = 0;
        }
      }

      // Calculate total stats
      int totalCardsReviewed = 0;
      int totalXP = 0;
      int totalMinutes = 0;
      int activeDays = 0;

      for (final activity in activityMap.values) {
        if (activity.cardsReviewed > 0) {
          activeDays++;
          totalCardsReviewed += activity.cardsReviewed;
          totalXP += activity.xpEarned;
          totalMinutes += activity.studyMinutes;
        }
      }

      final result = HeatmapCalendarData(
        activityMap: activityMap,
        intensityMap: intensityMap,
        currentStreak: currentStreak,
        longestStreak: longestStreak,
        totalCardsReviewed: totalCardsReviewed,
        totalXP: totalXP,
        totalMinutes: totalMinutes,
        activeDays: activeDays,
        startDate: startDate,
        endDate: endDate,
      );

      _setFeatureCache(cacheKey, result);
      return result;
    } catch (e) {
      Logger.error('Error getting heatmap data: $e');
      return cached ?? HeatmapCalendarData.empty();
    }
  }

  /// Get continue studying data (one-tap resume)
  Future<ContinueStudyingData?> getContinueStudyingData(String userId) async {
    final cacheKey = 'continue_studying_$userId';
    _clearExpiredFeatureCache();
    final cached = _getFeatureCache<ContinueStudyingData?>(cacheKey);

    if (!NetworkService().isOnline) {
      return cached;
    }

    try {
      // Get most recent incomplete session
      final sessionQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('status', isEqualTo: 'in_progress')
          .orderBy('startTime', descending: true)
          .limit(1)
          .get()
          .timeout(_sectionTimeout);

      if (sessionQuery.docs.isNotEmpty) {
        final data = sessionQuery.docs.first.data();
        final result = ContinueStudyingData(
          sessionId: sessionQuery.docs.first.id,
          type: ContinueStudyingType.incompleteSession,
          subjectId: data['subjectId'] as String?,
          subjectName: data['subjectName'] as String? ?? 'Unknown',
          progress: (data['progress'] as num?)?.toDouble() ?? 0.0,
          cardsRemaining: data['cardsRemaining'] as int? ?? 0,
          lastActivityTime: (data['lastActivityTime'] as Timestamp?)?.toDate(),
        );

        _setFeatureCache(cacheKey, result);
        return result;
      }

      // Get subject with most due cards
      final dueCardsQuery = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate', isLessThanOrEqualTo: Timestamp.now())
          .get()
          .timeout(_sectionTimeout);

      if (dueCardsQuery.docs.isNotEmpty) {
        // Group by subject
        final subjectCounts = <String, int>{};
        final subjectNames = <String, String>{};

        for (final doc in dueCardsQuery.docs) {
          final subjectId = doc.data()['subjectId'] as String? ?? 'unknown';
          final topic = doc.data()['topic'] as String? ?? 'Unknown';
          subjectCounts[subjectId] = (subjectCounts[subjectId] ?? 0) + 1;
          subjectNames[subjectId] = topic;
        }

        // Find subject with most due cards
        String? topSubjectId;
        int maxCount = 0;
        for (final entry in subjectCounts.entries) {
          if (entry.value > maxCount) {
            maxCount = entry.value;
            topSubjectId = entry.key;
          }
        }

        if (topSubjectId != null) {
          final result = ContinueStudyingData(
            type: ContinueStudyingType.dueCards,
            subjectId: topSubjectId,
            subjectName: subjectNames[topSubjectId] ?? 'Unknown',
            cardsRemaining: maxCount,
            progress: 0.0,
          );

          _setFeatureCache(cacheKey, result);
          return result;
        }
      }
      _setFeatureCache<ContinueStudyingData?>(cacheKey, null);
      return null;
    } catch (e) {
      Logger.error('Error getting continue studying data: $e');
      return cached;
    }
  }

  /// Get streak freeze status
  Future<StreakFreezeStatus> getStreakFreezeStatus(String userId) async {
    final cacheKey = 'streak_freeze_$userId';
    _clearExpiredFeatureCache();
    final cached = _getFeatureCache<StreakFreezeStatus>(cacheKey);

    if (!NetworkService().isOnline) {
      return cached ?? StreakFreezeStatus.empty();
    }

    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get()
          .timeout(_sectionTimeout);
      final userData = userDoc.data() ?? {};

      final result = StreakFreezeStatus(
        freezesOwned: userData['streakFreezes'] as int? ?? 0,
        freezesUsedThisWeek: userData['streakFreezesUsedThisWeek'] as int? ?? 0,
        maxFreezesPerWeek: 2,
        freezeCost: 50, // LP cost
        currentStreak: userData['currentStreak'] as int? ?? 0,
        streakAtRisk: _isStreakAtRisk(userData),
        lastStudyDate: (userData['lastStudyDate'] as Timestamp?)?.toDate(),
      );

      _setFeatureCache(cacheKey, result);
      return result;
    } catch (e) {
      Logger.error('Error getting streak freeze status: $e');
      return cached ?? StreakFreezeStatus.empty();
    }
  }

  bool _isStreakAtRisk(Map<String, dynamic> userData) {
    final lastStudy = (userData['lastStudyDate'] as Timestamp?)?.toDate();
    if (lastStudy == null) return false;

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final lastStudyDay =
        DateTime(lastStudy.year, lastStudy.month, lastStudy.day);

    // Streak is at risk if last study was yesterday and no activity today
    return lastStudyDay.isBefore(todayStart) &&
        now.difference(lastStudyDay).inDays <= 1;
  }

  /// Purchase streak freeze
  Future<bool> purchaseStreakFreeze(String userId) async {
    try {
      final userRef = _firestore.collection('users').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        final userData = userDoc.data() ?? {};

        final currentLP = userData['learningPoints'] as int? ?? 0;
        final currentFreezes = userData['streakFreezes'] as int? ?? 0;
        const freezeCost = 50;

        if (currentLP < freezeCost) {
          return false; // Not enough LP
        }

        transaction.update(userRef, {
          'learningPoints': currentLP - freezeCost,
          'streakFreezes': currentFreezes + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return true;
      });
    } catch (e) {
      Logger.error('Error purchasing streak freeze: $e');
      return false;
    }
  }

  /// Use streak freeze
  Future<bool> useStreakFreeze(String userId) async {
    try {
      final userRef = _firestore.collection('users').doc(userId);

      return await _firestore.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        final userData = userDoc.data() ?? {};

        final currentFreezes = userData['streakFreezes'] as int? ?? 0;
        final freezesUsedThisWeek =
            userData['streakFreezesUsedThisWeek'] as int? ?? 0;

        if (currentFreezes <= 0 || freezesUsedThisWeek >= 2) {
          return false; // No freezes or limit reached
        }

        transaction.update(userRef, {
          'streakFreezes': currentFreezes - 1,
          'streakFreezesUsedThisWeek': freezesUsedThisWeek + 1,
          'lastStreakFreezeUsed': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return true;
      });
    } catch (e) {
      Logger.error('Error using streak freeze: $e');
      return false;
    }
  }

  /// Get league/ranking data (Duolingo-style)
  Future<LeagueData> getLeagueData(String userId) async {
    final cacheKey = 'league_$userId';
    _clearExpiredFeatureCache();
    final cached = _getFeatureCache<LeagueData>(cacheKey);

    if (!NetworkService().isOnline) {
      return cached ?? LeagueData.empty();
    }

    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get()
          .timeout(_sectionTimeout);
      final userData = userDoc.data() ?? {};

      final currentLeague =
          LeagueTier.fromString(userData['league'] as String? ?? 'bronze');
      final weeklyXP = userData['weeklyXP'] as int? ?? 0;

      // Get weekly leaderboard for user's league
      final leaderboardQuery = await _firestore
          .collection('users')
          .where('league', isEqualTo: currentLeague.name)
          .orderBy('weeklyXP', descending: true)
          .limit(50)
          .get()
          .timeout(_sectionTimeout);

      final leaderboard = <LeaderboardEntry>[];
      int userRank = 0;

      for (int i = 0; i < leaderboardQuery.docs.length; i++) {
        final doc = leaderboardQuery.docs[i];
        final data = doc.data();

        if (doc.id == userId) {
          userRank = i + 1;
        }

        leaderboard.add(LeaderboardEntry(
          userId: doc.id,
          displayName: data['displayName'] as String? ?? 'User',
          profilePhotoUrl: data['profilePhotoUrl'] as String?,
          weeklyXP: data['weeklyXP'] as int? ?? 0,
          rank: i + 1,
          isCurrentUser: doc.id == userId,
        ));
      }

      // Determine promotion/demotion zone
      final promotionZone =
          leaderboard.length >= 10 ? 10 : leaderboard.length ~/ 3;
      final demotionZone = leaderboard.length -
          (leaderboard.length >= 10 ? 5 : leaderboard.length ~/ 5);

      final result = LeagueData(
        currentLeague: currentLeague,
        weeklyXP: weeklyXP,
        userRank: userRank,
        totalParticipants: leaderboard.length,
        leaderboard: leaderboard,
        promotionZone: promotionZone,
        demotionZone: demotionZone,
        isInPromotionZone: userRank > 0 && userRank <= promotionZone,
        isInDemotionZone: userRank > demotionZone,
        xpToNextRank: _calculateXPToNextRank(leaderboard, userRank),
        daysUntilReset: _daysUntilWeekReset(),
      );

      _setFeatureCache(cacheKey, result);
      return result;
    } catch (e) {
      Logger.error('Error getting league data: $e');
      return cached ?? LeagueData.empty();
    }
  }

  int _calculateXPToNextRank(List<LeaderboardEntry> leaderboard, int userRank) {
    if (userRank <= 1 || userRank > leaderboard.length) return 0;
    return leaderboard[userRank - 2].weeklyXP -
        leaderboard[userRank - 1].weeklyXP +
        1;
  }

  int _daysUntilWeekReset() {
    final now = DateTime.now();
    final daysUntilSunday = DateTime.sunday - now.weekday;
    return daysUntilSunday <= 0 ? 7 + daysUntilSunday : daysUntilSunday;
  }

  /// Update daily goal settings
  Future<void> updateDailyGoals(String userId,
      {int? cardGoal, int? xpGoal, int? timeGoal}) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (cardGoal != null) updates['dailyCardGoal'] = cardGoal;
      if (xpGoal != null) updates['dailyXPGoal'] = xpGoal;
      if (timeGoal != null) updates['dailyTimeGoalMinutes'] = timeGoal;

      await _firestore.collection('users').doc(userId).update(updates);
      clearCache(userId);
    } catch (e) {
      Logger.error('Error updating daily goals: $e');
      rethrow;
    }
  }

  /// Record daily activity (call at end of each study session)
  Future<void> recordDailyActivity(
    String userId, {
    required int cardsReviewed,
    required int xpEarned,
    required int studyMinutes,
    int battlesWon = 0,
  }) async {
    try {
      final today = DateTime.now();
      final dateKey =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final activityRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('daily_activity')
          .doc(dateKey);

      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(activityRef);

        if (doc.exists) {
          final data = doc.data()!;
          transaction.update(activityRef, {
            'cardsReviewed':
                (data['cardsReviewed'] as int? ?? 0) + cardsReviewed,
            'xpEarned': (data['xpEarned'] as int? ?? 0) + xpEarned,
            'studyMinutes': (data['studyMinutes'] as int? ?? 0) + studyMinutes,
            'battlesWon': (data['battlesWon'] as int? ?? 0) + battlesWon,
            'streakMaintained': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.set(activityRef, {
            'date': Timestamp.fromDate(
                DateTime(today.year, today.month, today.day)),
            'cardsReviewed': cardsReviewed,
            'xpEarned': xpEarned,
            'studyMinutes': studyMinutes,
            'battlesWon': battlesWon,
            'streakMaintained': true,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      // Update user's streak
      await _updateStreak(userId);

      clearCache(userId);
    } catch (e) {
      Logger.error('Error recording daily activity: $e');
    }
  }

  Future<void> _updateStreak(String userId) async {
    try {
      final userRef = _firestore.collection('users').doc(userId);

      await _firestore.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        final userData = userDoc.data() ?? {};

        final lastStudy = (userData['lastStudyDate'] as Timestamp?)?.toDate();
        final currentStreak = userData['currentStreak'] as int? ?? 0;
        final longestStreak = userData['longestStreak'] as int? ?? 0;

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        int newStreak = currentStreak;

        if (lastStudy == null) {
          newStreak = 1;
        } else {
          final lastStudyDay =
              DateTime(lastStudy.year, lastStudy.month, lastStudy.day);
          final daysDiff = today.difference(lastStudyDay).inDays;

          if (daysDiff == 0) {
            // Same day, streak unchanged
          } else if (daysDiff == 1) {
            // Consecutive day, increment streak
            newStreak = currentStreak + 1;
          } else {
            // Streak broken
            newStreak = 1;
          }
        }

        transaction.update(userRef, {
          'currentStreak': newStreak,
          'longestStreak':
              newStreak > longestStreak ? newStreak : longestStreak,
          'lastStudyDate': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      Logger.error('Error updating streak: $e');
    }
  }

  @override
  void dispose() {
    debugPrint('Dashboard2Service: Disposed');
  }
}

// ==========================================================================
// A+ DATA MODELS
// ==========================================================================

/// Daily goals data
class DailyGoalsData {
  final int dailyCardGoal;
  final int dailyXPGoal;
  final int dailyTimeGoalMinutes;
  final int cardsReviewedToday;
  final int xpEarnedToday;
  final int studyMinutesToday;
  final int dueCardsCount;
  final int newCardsCount;
  final bool isCardGoalMet;
  final bool isXPGoalMet;
  final bool isTimeGoalMet;
  final double cardProgress;
  final double xpProgress;
  final double timeProgress;

  DailyGoalsData({
    required this.dailyCardGoal,
    required this.dailyXPGoal,
    required this.dailyTimeGoalMinutes,
    required this.cardsReviewedToday,
    required this.xpEarnedToday,
    required this.studyMinutesToday,
    required this.dueCardsCount,
    required this.newCardsCount,
    required this.isCardGoalMet,
    required this.isXPGoalMet,
    required this.isTimeGoalMet,
    required this.cardProgress,
    required this.xpProgress,
    required this.timeProgress,
  });

  factory DailyGoalsData.empty() => DailyGoalsData(
        dailyCardGoal: 50,
        dailyXPGoal: 100,
        dailyTimeGoalMinutes: 30,
        cardsReviewedToday: 0,
        xpEarnedToday: 0,
        studyMinutesToday: 0,
        dueCardsCount: 0,
        newCardsCount: 0,
        isCardGoalMet: false,
        isXPGoalMet: false,
        isTimeGoalMet: false,
        cardProgress: 0.0,
        xpProgress: 0.0,
        timeProgress: 0.0,
      );

  bool get allGoalsMet => isCardGoalMet && isXPGoalMet && isTimeGoalMet;
  double get overallProgress => (cardProgress + xpProgress + timeProgress) / 3;
}

/// Day activity for heatmap
class DayActivity {
  final DateTime date;
  final int cardsReviewed;
  final int xpEarned;
  final int studyMinutes;
  final int battlesWon;
  final bool streakMaintained;

  DayActivity({
    required this.date,
    required this.cardsReviewed,
    required this.xpEarned,
    required this.studyMinutes,
    required this.battlesWon,
    required this.streakMaintained,
  });
}

/// Heatmap calendar data
class HeatmapCalendarData {
  final Map<DateTime, DayActivity> activityMap;
  final Map<DateTime, int> intensityMap;
  final int currentStreak;
  final int longestStreak;
  final int totalCardsReviewed;
  final int totalXP;
  final int totalMinutes;
  final int activeDays;
  final DateTime startDate;
  final DateTime endDate;

  HeatmapCalendarData({
    required this.activityMap,
    required this.intensityMap,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalCardsReviewed,
    required this.totalXP,
    required this.totalMinutes,
    required this.activeDays,
    required this.startDate,
    required this.endDate,
  });

  factory HeatmapCalendarData.empty() => HeatmapCalendarData(
        activityMap: {},
        intensityMap: {},
        currentStreak: 0,
        longestStreak: 0,
        totalCardsReviewed: 0,
        totalXP: 0,
        totalMinutes: 0,
        activeDays: 0,
        startDate: DateTime.now().subtract(const Duration(days: 365)),
        endDate: DateTime.now(),
      );
}

/// Continue studying data
enum ContinueStudyingType { incompleteSession, dueCards, newCards }

class ContinueStudyingData {
  final String? sessionId;
  final ContinueStudyingType type;
  final String? subjectId;
  final String subjectName;
  final double progress;
  final int cardsRemaining;
  final DateTime? lastActivityTime;

  ContinueStudyingData({
    this.sessionId,
    required this.type,
    this.subjectId,
    required this.subjectName,
    required this.progress,
    required this.cardsRemaining,
    this.lastActivityTime,
  });

  String get actionText {
    switch (type) {
      case ContinueStudyingType.incompleteSession:
        return 'Continue Session';
      case ContinueStudyingType.dueCards:
        return 'Review $cardsRemaining Due Cards';
      case ContinueStudyingType.newCards:
        return 'Learn $cardsRemaining New Cards';
    }
  }
}

/// Streak freeze status
class StreakFreezeStatus {
  final int freezesOwned;
  final int freezesUsedThisWeek;
  final int maxFreezesPerWeek;
  final int freezeCost;
  final int currentStreak;
  final bool streakAtRisk;
  final DateTime? lastStudyDate;

  StreakFreezeStatus({
    required this.freezesOwned,
    required this.freezesUsedThisWeek,
    required this.maxFreezesPerWeek,
    required this.freezeCost,
    required this.currentStreak,
    required this.streakAtRisk,
    this.lastStudyDate,
  });

  factory StreakFreezeStatus.empty() => StreakFreezeStatus(
        freezesOwned: 0,
        freezesUsedThisWeek: 0,
        maxFreezesPerWeek: 2,
        freezeCost: 50,
        currentStreak: 0,
        streakAtRisk: false,
      );

  bool get canUseFreezeToday =>
      freezesOwned > 0 && freezesUsedThisWeek < maxFreezesPerWeek;
}

/// League tier (Duolingo-style)
enum LeagueTier {
  bronze,
  silver,
  gold,
  platinum,
  diamond,
  master,
  grandmaster;

  static LeagueTier fromString(String value) {
    return LeagueTier.values.firstWhere(
      (t) => t.name == value.toLowerCase(),
      orElse: () => LeagueTier.bronze,
    );
  }

  String get displayName {
    switch (this) {
      case LeagueTier.bronze:
        return 'Bronze';
      case LeagueTier.silver:
        return 'Silver';
      case LeagueTier.gold:
        return 'Gold';
      case LeagueTier.platinum:
        return 'Platinum';
      case LeagueTier.diamond:
        return 'Diamond';
      case LeagueTier.master:
        return 'Master';
      case LeagueTier.grandmaster:
        return 'Grandmaster';
    }
  }

  LeagueTier? get nextTier {
    final idx = index + 1;
    return idx < LeagueTier.values.length ? LeagueTier.values[idx] : null;
  }
}

/// Leaderboard entry
class LeaderboardEntry {
  final String userId;
  final String displayName;
  final String? profilePhotoUrl;
  final int weeklyXP;
  final int rank;
  final bool isCurrentUser;

  LeaderboardEntry({
    required this.userId,
    required this.displayName,
    this.profilePhotoUrl,
    required this.weeklyXP,
    required this.rank,
    required this.isCurrentUser,
  });
}

/// League data
class LeagueData {
  final LeagueTier currentLeague;
  final int weeklyXP;
  final int userRank;
  final int totalParticipants;
  final List<LeaderboardEntry> leaderboard;
  final int promotionZone;
  final int demotionZone;
  final bool isInPromotionZone;
  final bool isInDemotionZone;
  final int xpToNextRank;
  final int daysUntilReset;

  LeagueData({
    required this.currentLeague,
    required this.weeklyXP,
    required this.userRank,
    required this.totalParticipants,
    required this.leaderboard,
    required this.promotionZone,
    required this.demotionZone,
    required this.isInPromotionZone,
    required this.isInDemotionZone,
    required this.xpToNextRank,
    required this.daysUntilReset,
  });

  factory LeagueData.empty() => LeagueData(
        currentLeague: LeagueTier.bronze,
        weeklyXP: 0,
        userRank: 0,
        totalParticipants: 0,
        leaderboard: [],
        promotionZone: 0,
        demotionZone: 0,
        isInPromotionZone: false,
        isInDemotionZone: false,
        xpToNextRank: 0,
        daysUntilReset: 7,
      );
}
