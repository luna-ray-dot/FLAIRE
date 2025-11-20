import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a seek event during podcast playback
class SeekEvent {
  final int fromPosition; // Position in seconds
  final int toPosition; // Position in seconds
  final DateTime timestamp;

  SeekEvent({
    required this.fromPosition,
    required this.toPosition,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'fromPosition': fromPosition,
      'toPosition': toPosition,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory SeekEvent.fromMap(Map<String, dynamic> map) {
    return SeekEvent(
      fromPosition: map['fromPosition'] ?? 0,
      toPosition: map['toPosition'] ?? 0,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }
}

/// Represents a single listening session
class ListeningSession {
  final String sessionId;
  final String userId;
  final String podcastId;
  final DateTime startTime;
  final DateTime? endTime;
  final int secondsListened; // Total seconds listened
  final double completionPercentage; // 0-100
  final List<SeekEvent> seekEvents;
  final String deviceType; // 'android', 'ios', 'web'
  final String? location; // Optional geographic location
  final bool completed; // Whether the session reached the end

  ListeningSession({
    required this.sessionId,
    required this.userId,
    required this.podcastId,
    required this.startTime,
    this.endTime,
    required this.secondsListened,
    required this.completionPercentage,
    required this.seekEvents,
    required this.deviceType,
    this.location,
    required this.completed,
  });

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'userId': userId,
      'podcastId': podcastId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'secondsListened': secondsListened,
      'completionPercentage': completionPercentage,
      'seekEvents': seekEvents.map((e) => e.toMap()).toList(),
      'deviceType': deviceType,
      'location': location,
      'completed': completed,
    };
  }

  factory ListeningSession.fromMap(Map<String, dynamic> map) {
    return ListeningSession(
      sessionId: map['sessionId'] ?? '',
      userId: map['userId'] ?? '',
      podcastId: map['podcastId'] ?? '',
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: map['endTime'] != null
          ? (map['endTime'] as Timestamp).toDate()
          : null,
      secondsListened: map['secondsListened'] ?? 0,
      completionPercentage: (map['completionPercentage'] ?? 0.0).toDouble(),
      seekEvents: (map['seekEvents'] as List?)
              ?.map((e) => SeekEvent.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      deviceType: map['deviceType'] ?? 'unknown',
      location: map['location'],
      completed: map['completed'] ?? false,
    );
  }

  /// Calculate average listen duration
  Duration get duration {
    if (endTime != null) {
      return endTime!.difference(startTime);
    }
    return Duration.zero;
  }
}

/// Aggregated analytics for a podcast
class PodcastAnalytics {
  final String podcastId;
  final int totalPlays; // Total number of times played
  final int uniqueListeners; // Number of unique users
  final double avgCompletionRate; // Average completion percentage (0-100)
  final Map<int, int> dropOffPoints; // Timestamp (seconds) -> dropout count
  final DateTime lastUpdated;
  final int totalListenTime; // Total seconds listened across all sessions
  final Map<String, int> deviceTypes; // Device type -> count
  final Map<String, int> geoLocations; // Location -> count
  final int completedListens; // Number of sessions that reached 95%+ completion
  final double avgListenDuration; // Average listen duration in seconds

  PodcastAnalytics({
    required this.podcastId,
    required this.totalPlays,
    required this.uniqueListeners,
    required this.avgCompletionRate,
    required this.dropOffPoints,
    required this.lastUpdated,
    required this.totalListenTime,
    required this.deviceTypes,
    required this.geoLocations,
    required this.completedListens,
    required this.avgListenDuration,
  });

  Map<String, dynamic> toMap() {
    return {
      'podcastId': podcastId,
      'totalPlays': totalPlays,
      'uniqueListeners': uniqueListeners,
      'avgCompletionRate': avgCompletionRate,
      'dropOffPoints': dropOffPoints,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'totalListenTime': totalListenTime,
      'deviceTypes': deviceTypes,
      'geoLocations': geoLocations,
      'completedListens': completedListens,
      'avgListenDuration': avgListenDuration,
    };
  }

  factory PodcastAnalytics.fromMap(Map<String, dynamic> map) {
    return PodcastAnalytics(
      podcastId: map['podcastId'] ?? '',
      totalPlays: map['totalPlays'] ?? 0,
      uniqueListeners: map['uniqueListeners'] ?? 0,
      avgCompletionRate: (map['avgCompletionRate'] ?? 0.0).toDouble(),
      dropOffPoints: Map<int, int>.from(map['dropOffPoints'] ?? {}),
      lastUpdated: (map['lastUpdated'] as Timestamp).toDate(),
      totalListenTime: map['totalListenTime'] ?? 0,
      deviceTypes: Map<String, int>.from(map['deviceTypes'] ?? {}),
      geoLocations: Map<String, int>.from(map['geoLocations'] ?? {}),
      completedListens: map['completedListens'] ?? 0,
      avgListenDuration: (map['avgListenDuration'] ?? 0.0).toDouble(),
    );
  }

  /// Calculate completion rate percentage
  double get completionRatePercentage => avgCompletionRate;

  /// Get formatted total listen time
  String get formattedTotalListenTime {
    final hours = totalListenTime ~/ 3600;
    final minutes = (totalListenTime % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  /// Get most popular device type
  String? get mostPopularDevice {
    if (deviceTypes.isEmpty) return null;
    return deviceTypes.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  /// Get engagement rate (completed listens / total plays)
  double get engagementRate {
    if (totalPlays == 0) return 0.0;
    return (completedListens / totalPlays) * 100;
  }

  /// Create empty analytics for new podcast
  factory PodcastAnalytics.empty(String podcastId) {
    return PodcastAnalytics(
      podcastId: podcastId,
      totalPlays: 0,
      uniqueListeners: 0,
      avgCompletionRate: 0.0,
      dropOffPoints: {},
      lastUpdated: DateTime.now(),
      totalListenTime: 0,
      deviceTypes: {},
      geoLocations: {},
      completedListens: 0,
      avgListenDuration: 0.0,
    );
  }
}

/// Daily analytics snapshot for trend analysis
class DailyPodcastAnalytics {
  final String podcastId;
  final DateTime date;
  final int plays;
  final int uniqueListeners;
  final double avgCompletionRate;
  final int totalListenTime;

  DailyPodcastAnalytics({
    required this.podcastId,
    required this.date,
    required this.plays,
    required this.uniqueListeners,
    required this.avgCompletionRate,
    required this.totalListenTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'podcastId': podcastId,
      'date': Timestamp.fromDate(date),
      'plays': plays,
      'uniqueListeners': uniqueListeners,
      'avgCompletionRate': avgCompletionRate,
      'totalListenTime': totalListenTime,
    };
  }

  factory DailyPodcastAnalytics.fromMap(Map<String, dynamic> map) {
    return DailyPodcastAnalytics(
      podcastId: map['podcastId'] ?? '',
      date: (map['date'] as Timestamp).toDate(),
      plays: map['plays'] ?? 0,
      uniqueListeners: map['uniqueListeners'] ?? 0,
      avgCompletionRate: (map['avgCompletionRate'] ?? 0.0).toDouble(),
      totalListenTime: map['totalListenTime'] ?? 0,
    );
  }
}
