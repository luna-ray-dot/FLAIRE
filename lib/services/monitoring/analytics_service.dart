import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

/// Analytics Service
///
/// Tracks user behavior, feature usage, and system performance
/// for data-driven product improvements
class AnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  /// Initialize analytics
  Future<void> initialize() async {
    final userId = _auth.currentUser?.uid;
    if (userId != null) {
      await _analytics.setUserId(id: userId);
    }
  }

  // ============================================================================
  // PODCAST EVENTS
  // ============================================================================

  /// Track podcast generation started
  Future<void> trackPodcastGenerationStarted({
    required String podcastId,
    required int documentCount,
    required String voice,
    required String tone,
    required String pacing,
    required String depth,
    String? musicMood,
  }) async {
    await _trackEvent('podcast_generation_started', {
      'podcast_id': podcastId,
      'document_count': documentCount,
      'voice': voice,
      'tone': tone,
      'pacing': pacing,
      'depth': depth,
      'music_mood': musicMood ?? 'none',
    });
  }

  /// Track podcast generation completed
  Future<void> trackPodcastGenerationCompleted({
    required String podcastId,
    required Duration duration,
    required int audioLengthSeconds,
    required int wordCount,
    bool hadErrors = false,
  }) async {
    await _trackEvent('podcast_generation_completed', {
      'podcast_id': podcastId,
      'generation_duration_seconds': duration.inSeconds,
      'audio_length_seconds': audioLengthSeconds,
      'word_count': wordCount,
      'had_errors': hadErrors,
    });
  }

  /// Track podcast generation failed
  Future<void> trackPodcastGenerationFailed({
    required String podcastId,
    required String stage,
    required String errorType,
    Duration? duration,
  }) async {
    await _trackEvent('podcast_generation_failed', {
      'podcast_id': podcastId,
      'failed_stage': stage,
      'error_type': errorType,
      'duration_seconds': duration?.inSeconds,
    });
  }

  /// Track podcast playback
  Future<void> trackPodcastPlayback({
    required String podcastId,
    required String action, // play, pause, skip, complete
    int? positionSeconds,
    double? playbackSpeed,
  }) async {
    await _trackEvent('podcast_playback', {
      'podcast_id': podcastId,
      'action': action,
      'position_seconds': positionSeconds,
      'playback_speed': playbackSpeed,
    });
  }

  /// Track podcast shared
  Future<void> trackPodcastShared({
    required String podcastId,
    required String method, // link, file, social
  }) async {
    await _trackEvent('podcast_shared', {
      'podcast_id': podcastId,
      'share_method': method,
    });
  }

  /// Track podcast deleted
  Future<void> trackPodcastDeleted({
    required String podcastId,
    required int ageInDays,
  }) async {
    await _trackEvent('podcast_deleted', {
      'podcast_id': podcastId,
      'age_in_days': ageInDays,
    });
  }

  // ============================================================================
  // FEATURE USAGE EVENTS
  // ============================================================================

  /// Track RAG feature usage
  Future<void> trackRAGUsage({
    required String sessionId,
    required int documentCount,
    required int chunkCount,
    required int queryCount,
    required Duration processingTime,
  }) async {
    await _trackEvent('rag_feature_used', {
      'session_id': sessionId,
      'document_count': documentCount,
      'chunk_count': chunkCount,
      'query_count': queryCount,
      'processing_time_seconds': processingTime.inSeconds,
    });
  }

  /// Track transcript export
  Future<void> trackTranscriptExport({
    required String podcastId,
    required String format, // txt, srt, pdf
  }) async {
    await _trackEvent('transcript_exported', {
      'podcast_id': podcastId,
      'format': format,
    });
  }

  /// Track voice changed
  Future<void> trackVoiceChanged({
    required String fromVoice,
    required String toVoice,
  }) async {
    await _trackEvent('voice_changed', {
      'from_voice': fromVoice,
      'to_voice': toVoice,
    });
  }

  /// Track playback speed changed
  Future<void> trackPlaybackSpeedChanged({
    required double fromSpeed,
    required double toSpeed,
  }) async {
    await _trackEvent('playback_speed_changed', {
      'from_speed': fromSpeed,
      'to_speed': toSpeed,
    });
  }

  // ============================================================================
  // PERFORMANCE EVENTS
  // ============================================================================

  /// Track API performance
  Future<void> trackAPIPerformance({
    required String apiName,
    required String endpoint,
    required Duration duration,
    required bool success,
    int? statusCode,
  }) async {
    await _trackEvent('api_performance', {
      'api_name': apiName,
      'endpoint': endpoint,
      'duration_ms': duration.inMilliseconds,
      'success': success,
      'status_code': statusCode,
    });
  }

  /// Track rate limit hit
  Future<void> trackRateLimitHit({
    required String resource,
    required int limit,
  }) async {
    await _trackEvent('rate_limit_hit', {
      'resource': resource,
      'limit': limit,
    });
  }

  // ============================================================================
  // USER FEEDBACK EVENTS
  // ============================================================================

  /// Track user feedback
  Future<void> trackUserFeedback({
    required String feature,
    required int rating, // 1-5
    String? comment,
  }) async {
    await _trackEvent('user_feedback', {
      'feature': feature,
      'rating': rating,
      'has_comment': comment != null && comment.isNotEmpty,
    });

    // Store detailed feedback in Firestore
    final userId = _auth.currentUser?.uid;
    if (userId != null) {
      await _firestore.collection('user_feedback').add({
        'userId': userId,
        'feature': feature,
        'rating': rating,
        'comment': comment,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  // ============================================================================
  // INTERNAL METHODS
  // ============================================================================

  /// Track custom event
  Future<void> _trackEvent(String name, Map<String, Object?> parameters) async {
    try {
      // Log to Firebase Analytics (remove null values)
      final cleanParams = Map<String, Object>.fromEntries(
        parameters.entries
            .where((entry) => entry.value != null)
            .map((entry) => MapEntry(entry.key, entry.value!)),
      );

      await _analytics.logEvent(
        name: name,
        parameters: cleanParams,
      );

      // Store in Firestore for custom analytics
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        await _firestore.collection('analytics_events').add({
          'userId': userId,
          'eventName': name,
          'parameters': parameters,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('⚠️ Failed to track event $name: $e');
    }
  }

  /// Get usage statistics
  Future<Map<String, dynamic>> getUserStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    final podcasts = await _firestore
        .collection('user_podcasts')
        .where('userId', isEqualTo: userId)
        .get();

    final completedPodcasts = podcasts.docs
        .where((doc) => doc.data()['status'] == 'completed')
        .length;

    final totalDuration = podcasts.docs.fold<int>(
      0,
      (total, doc) => total + (doc.data()['duration'] as int? ?? 0),
    );

    return {
      'totalPodcasts': podcasts.docs.length,
      'completedPodcasts': completedPodcasts,
      'totalDurationMinutes': (totalDuration / 60).round(),
      'joinedDate': _auth.currentUser?.metadata.creationTime?.toIso8601String(),
    };
  }
}
