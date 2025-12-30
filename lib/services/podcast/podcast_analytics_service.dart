import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/podcast/podcast_analytics.dart';
import '../../utils/logger.dart';

/// Service for tracking and analyzing podcast usage
class PodcastAnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection references
  CollectionReference get _analyticsCollection =>
      _firestore.collection('podcast_analytics');
  CollectionReference get _sessionsCollection =>
      _firestore.collection('listening_sessions');
  CollectionReference get _dailyAnalyticsCollection =>
      _firestore.collection('daily_podcast_analytics');

  /// Start a new listening session
  Future<String> startSession(String podcastId) async {
    try {
      final userId = _auth.currentUser?.uid ?? 'anonymous';
      final sessionId = _sessionsCollection.doc().id;

      final session = ListeningSession(
        sessionId: sessionId,
        userId: userId,
        podcastId: podcastId,
        startTime: DateTime.now(),
        secondsListened: 0,
        completionPercentage: 0.0,
        seekEvents: [],
        deviceType: _getDeviceType(),
        completed: false,
      );

      await _sessionsCollection.doc(sessionId).set(session.toMap());

      // Increment play count
      await _incrementPlayCount(podcastId, userId);

      Logger.info(
          'Started listening session: $sessionId for podcast: $podcastId');
      return sessionId;
    } catch (e) {
      Logger.error('Error starting session', null, e);
      rethrow;
    }
  }

  /// Update session with current playback position
  Future<void> updateSession(
    String sessionId,
    int currentPosition,
    int totalDuration,
  ) async {
    try {
      if (totalDuration == 0) return;

      final completionPercentage = (currentPosition / totalDuration) * 100;

      await _sessionsCollection.doc(sessionId).update({
        'secondsListened': currentPosition,
        'completionPercentage': completionPercentage,
        'completed': completionPercentage >= 95.0,
      });
    } catch (e) {
      Logger.error('Error updating session', null, e);
    }
  }

  /// End a listening session
  Future<void> endSession(
    String sessionId,
    int finalPosition,
    int totalDuration,
  ) async {
    try {
      final doc = await _sessionsCollection.doc(sessionId).get();
      if (!doc.exists) return;

      final session =
          ListeningSession.fromMap(doc.data() as Map<String, dynamic>);
      final completionPercentage =
          totalDuration > 0 ? (finalPosition / totalDuration) * 100 : 0.0;

      await _sessionsCollection.doc(sessionId).update({
        'endTime': Timestamp.now(),
        'secondsListened': finalPosition,
        'completionPercentage': completionPercentage,
        'completed': completionPercentage >= 95.0,
      });

      // Update aggregated analytics
      await _updateAggregatedAnalytics(session.podcastId);

      Logger.info(
          'Ended session: $sessionId with ${completionPercentage.toStringAsFixed(1)}% completion');
    } catch (e) {
      Logger.error('Error ending session', null, e);
    }
  }

  /// Track a seek event
  Future<void> trackSeek(
    String sessionId,
    int fromPosition,
    int toPosition,
  ) async {
    try {
      final doc = await _sessionsCollection.doc(sessionId).get();
      if (!doc.exists) return;

      final session =
          ListeningSession.fromMap(doc.data() as Map<String, dynamic>);
      final newSeekEvent = SeekEvent(
        fromPosition: fromPosition,
        toPosition: toPosition,
        timestamp: DateTime.now(),
      );

      final updatedSeekEvents = [...session.seekEvents, newSeekEvent];

      await _sessionsCollection.doc(sessionId).update({
        'seekEvents': updatedSeekEvents.map((e) => e.toMap()).toList(),
      });
    } catch (e) {
      Logger.error('Error tracking seek event', null, e);
    }
  }

  /// Get analytics for a specific podcast
  Future<PodcastAnalytics> getAnalytics(String podcastId) async {
    try {
      final doc = await _analyticsCollection.doc(podcastId).get();

      if (!doc.exists) {
        return PodcastAnalytics.empty(podcastId);
      }

      return PodcastAnalytics.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      Logger.error('Error getting analytics', null, e);
      return PodcastAnalytics.empty(podcastId);
    }
  }

  /// Get all sessions for a podcast
  Future<List<ListeningSession>> getSessions(String podcastId) async {
    try {
      final snapshot = await _sessionsCollection
          .where('podcastId', isEqualTo: podcastId)
          .orderBy('startTime', descending: true)
          .limit(100)
          .get();

      return snapshot.docs
          .map((doc) =>
              ListeningSession.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Error getting sessions', null, e);
      return [];
    }
  }

  /// Get daily analytics for a podcast
  Future<List<DailyPodcastAnalytics>> getDailyAnalytics(
    String podcastId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final snapshot = await _dailyAnalyticsCollection
          .where('podcastId', isEqualTo: podcastId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('date', descending: false)
          .get();

      return snapshot.docs
          .map((doc) =>
              DailyPodcastAnalytics.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Error getting daily analytics', null, e);
      return [];
    }
  }

  /// Get user's listening history
  Future<List<ListeningSession>> getUserHistory(String userId) async {
    try {
      final snapshot = await _sessionsCollection
          .where('userId', isEqualTo: userId)
          .orderBy('startTime', descending: true)
          .limit(50)
          .get();

      return snapshot.docs
          .map((doc) =>
              ListeningSession.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Error getting user history', null, e);
      return [];
    }
  }

  /// Get user's total listening time
  Future<int> getUserTotalListenTime(String userId) async {
    try {
      final snapshot =
          await _sessionsCollection.where('userId', isEqualTo: userId).get();

      int totalSeconds = 0;
      for (final doc in snapshot.docs) {
        final session =
            ListeningSession.fromMap(doc.data() as Map<String, dynamic>);
        totalSeconds += session.secondsListened;
      }

      return totalSeconds;
    } catch (e) {
      Logger.error('Error getting total listen time', null, e);
      return 0;
    }
  }

  // Private helper methods

  Future<void> _incrementPlayCount(String podcastId, String userId) async {
    try {
      final analyticsRef = _analyticsCollection.doc(podcastId);
      final doc = await analyticsRef.get();

      if (doc.exists) {
        await analyticsRef.update({
          'totalPlays': FieldValue.increment(1),
          'lastUpdated': Timestamp.now(),
        });

        // Check if this is a new unique listener
        final sessions = await _sessionsCollection
            .where('podcastId', isEqualTo: podcastId)
            .where('userId', isEqualTo: userId)
            .limit(1)
            .get();

        if (sessions.docs.length == 1) {
          // First time this user is listening
          await analyticsRef.update({
            'uniqueListeners': FieldValue.increment(1),
          });
        }
      } else {
        // Create new analytics document
        final analytics = PodcastAnalytics.empty(podcastId);
        await analyticsRef.set(analytics.toMap());
        await analyticsRef.update({
          'totalPlays': 1,
          'uniqueListeners': 1,
        });
      }

      // Update daily analytics
      await _updateDailyAnalytics(podcastId);
    } catch (e) {
      Logger.error('Error incrementing play count', null, e);
    }
  }

  Future<void> _updateAggregatedAnalytics(String podcastId) async {
    try {
      final sessions = await getSessions(podcastId);
      if (sessions.isEmpty) return;

      // Calculate aggregated metrics
      final totalPlays = sessions.length;
      final uniqueUsers = sessions.map((s) => s.userId).toSet().length;
      final avgCompletion = sessions.isNotEmpty
          ? sessions
                  .map((s) => s.completionPercentage)
                  .reduce((a, b) => a + b) /
              sessions.length
          : 0.0;
      final completedCount =
          sessions.where((s) => s.completionPercentage >= 95.0).length;
      final totalListenTime =
          sessions.map((s) => s.secondsListened).reduce((a, b) => a + b);
      final avgDuration = totalListenTime / totalPlays;

      // Count device types
      final Map<String, int> deviceTypes = {};
      for (final session in sessions) {
        deviceTypes[session.deviceType] =
            (deviceTypes[session.deviceType] ?? 0) + 1;
      }

      // Calculate drop-off points (simplified - every 10% mark)
      final Map<int, int> dropOffPoints = {};
      for (int i = 10; i <= 90; i += 10) {
        final droppedAtPoint = sessions.where((s) {
          return s.completionPercentage >= (i - 10) &&
              s.completionPercentage < i &&
              !s.completed;
        }).length;
        if (droppedAtPoint > 0) {
          dropOffPoints[i] = droppedAtPoint;
        }
      }

      await _analyticsCollection.doc(podcastId).update({
        'totalPlays': totalPlays,
        'uniqueListeners': uniqueUsers,
        'avgCompletionRate': avgCompletion,
        'completedListens': completedCount,
        'totalListenTime': totalListenTime,
        'avgListenDuration': avgDuration,
        'deviceTypes': deviceTypes,
        'dropOffPoints': dropOffPoints,
        'lastUpdated': Timestamp.now(),
      });
    } catch (e) {
      Logger.error('Error updating aggregated analytics', null, e);
    }
  }

  Future<void> _updateDailyAnalytics(String podcastId) async {
    try {
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      // Get today's sessions
      final snapshot = await _sessionsCollection
          .where('podcastId', isEqualTo: podcastId)
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .where('startTime', isLessThan: Timestamp.fromDate(todayEnd))
          .get();

      if (snapshot.docs.isEmpty) return;

      final sessions = snapshot.docs
          .map((doc) =>
              ListeningSession.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      final plays = sessions.length;
      final uniqueListeners = sessions.map((s) => s.userId).toSet().length;
      final avgCompletion = sessions.isNotEmpty
          ? sessions
                  .map((s) => s.completionPercentage)
                  .reduce((a, b) => a + b) /
              sessions.length
          : 0.0;
      final totalListenTime =
          sessions.map((s) => s.secondsListened).reduce((a, b) => a + b);

      final dailyAnalytics = DailyPodcastAnalytics(
        podcastId: podcastId,
        date: todayStart,
        plays: plays,
        uniqueListeners: uniqueListeners,
        avgCompletionRate: avgCompletion,
        totalListenTime: totalListenTime,
      );

      // Use date-based document ID for easy querying
      final docId = '${podcastId}_${todayStart.millisecondsSinceEpoch}';
      await _dailyAnalyticsCollection.doc(docId).set(dailyAnalytics.toMap());
    } catch (e) {
      Logger.error('Error updating daily analytics', null, e);
    }
  }

  String _getDeviceType() {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isWindows) return 'windows';
    if (Platform.isLinux) return 'linux';
    return 'unknown';
  }

  /// Track when a podcast is saved to gallery
  Future<void> logPodcastSavedToGallery(String podcastId) async {
    try {
      final userId = _auth.currentUser?.uid ?? 'anonymous';

      // Increment gallery save count in podcast analytics
      await _analyticsCollection.doc(podcastId).set({
        'gallerySaves': FieldValue.increment(1),
        'lastGallerySave': Timestamp.now(),
      }, SetOptions(merge: true));

      // Log individual save event
      await _firestore.collection('podcast_gallery_saves').add({
        'podcastId': podcastId,
        'userId': userId,
        'timestamp': Timestamp.now(),
        'deviceType': _getDeviceType(),
      });

      Logger.info('Tracked gallery save for podcast: $podcastId');
    } catch (e) {
      Logger.error('Error tracking gallery save', null, e);
    }
  }
}
