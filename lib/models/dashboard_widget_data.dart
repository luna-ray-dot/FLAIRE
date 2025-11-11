import 'package:flutter/material.dart';

/// 🆕 Dashboard 2.0 Widget Data Models
/// These models define the structure for dashboard widgets/cards

/// Mastery visualization widget data
class MasteryWidgetData {
  final double overallMastery;
  final Map<String, double> subjectMastery;
  final List<String> improvingSubjects;
  final List<String> decliningSubjects;
  final DateTime lastUpdated;

  MasteryWidgetData({
    required this.overallMastery,
    required this.subjectMastery,
    required this.improvingSubjects,
    required this.decliningSubjects,
    required this.lastUpdated,
  });

  /// Get color based on mastery level
  Color getMasteryColor(double mastery) {
    if (mastery >= 0.8) return Colors.green;
    if (mastery >= 0.6) return Colors.blue;
    if (mastery >= 0.4) return Colors.orange;
    return Colors.red;
  }

  /// Get mastery level text
  String getMasteryLevel(double mastery) {
    if (mastery >= 0.8) return 'Expert';
    if (mastery >= 0.6) return 'Proficient';
    if (mastery >= 0.4) return 'Learning';
    return 'Beginner';
  }
}

/// Subject XP widget data
class SubjectXPWidgetData {
  final String subject;
  final int currentXP;
  final int level;
  final int xpForNextLevel;
  final double progress; // 0.0-1.0
  final double mastery;
  final String trend; // 'up', 'down', 'stable'

  SubjectXPWidgetData({
    required this.subject,
    required this.currentXP,
    required this.level,
    required this.xpForNextLevel,
    required this.progress,
    required this.mastery,
    required this.trend,
  });

  /// Calculate XP needed for next level
  static int calculateXPForLevel(int level) {
    return level * 1000; // 1000 XP per level
  }

  /// Get trend icon
  IconData getTrendIcon() {
    switch (trend) {
      case 'up':
        return Icons.trending_up;
      case 'down':
        return Icons.trending_down;
      default:
        return Icons.trending_flat;
    }
  }

  /// Get trend color
  Color getTrendColor() {
    switch (trend) {
      case 'up':
        return Colors.green;
      case 'down':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

/// Weak spot alert widget data
class WeakSpotAlertWidgetData {
  final String subject;
  final String topic;
  final double masteryLevel;
  final int daysSinceReview;
  final String urgency; // 'critical', 'high', 'medium'
  final String recommendation;
  final bool hasDecayed;

  WeakSpotAlertWidgetData({
    required this.subject,
    required this.topic,
    required this.masteryLevel,
    required this.daysSinceReview,
    required this.urgency,
    required this.recommendation,
    this.hasDecayed = false,
  });

  /// Get urgency color
  Color getUrgencyColor() {
    switch (urgency) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      default:
        return Colors.yellow;
    }
  }

  /// Get urgency icon
  IconData getUrgencyIcon() {
    switch (urgency) {
      case 'critical':
        return Icons.warning_amber_rounded;
      case 'high':
        return Icons.error_outline;
      default:
        return Icons.info_outline;
    }
  }

  /// Get days since review text
  String getDaysSinceReviewText() {
    if (daysSinceReview == 0) return 'Today';
    if (daysSinceReview == 1) return 'Yesterday';
    return '$daysSinceReview days ago';
  }
}

/// Battle suggestion widget data
class BattleSuggestionWidgetData {
  final String subject;
  final String reason;
  final List<String> targetTopics;
  final String battleMode;
  final int estimatedXP;
  final double masteryImpact;
  final String difficulty;

  BattleSuggestionWidgetData({
    required this.subject,
    required this.reason,
    required this.targetTopics,
    required this.battleMode,
    required this.estimatedXP,
    required this.masteryImpact,
    required this.difficulty,
  });

  /// Get battle mode icon
  IconData getBattleModeIcon() {
    switch (battleMode) {
      case 'speedRace':
        return Icons.flash_on;
      case 'accuracyDuel':
        return Icons.adjust;
      case 'teamBattle':
        return Icons.groups;
      case 'survival':
        return Icons.shield;
      case 'marathon':
        return Icons.flag;
      default:
        return Icons.sports_esports;
    }
  }

  /// Get battle mode display name
  String getBattleModeDisplayName() {
    switch (battleMode) {
      case 'speedRace':
        return 'Speed Race';
      case 'accuracyDuel':
        return 'Accuracy Duel';
      case 'teamBattle':
        return 'Team Battle';
      case 'survival':
        return 'Survival';
      case 'marathon':
        return 'Marathon';
      default:
        return 'Battle';
    }
  }

  /// Get difficulty color
  Color getDifficultyColor() {
    switch (difficulty) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
}

/// Friend activity widget data
class FriendActivityWidgetData {
  final String friendId;
  final String friendUsername;
  final String friendAvatarUrl;
  final String activityType;
  final String description;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  FriendActivityWidgetData({
    required this.friendId,
    required this.friendUsername,
    required this.friendAvatarUrl,
    required this.activityType,
    required this.description,
    required this.timestamp,
    required this.metadata,
  });

  /// Get activity icon
  IconData getActivityIcon() {
    switch (activityType) {
      case 'battle_won':
        return Icons.emoji_events;
      case 'study_session':
        return Icons.school;
      case 'level_up':
        return Icons.star;
      case 'achievement':
        return Icons.military_tech;
      case 'material_shared':
        return Icons.share;
      default:
        return Icons.notifications;
    }
  }

  /// Get activity color
  Color getActivityColor() {
    switch (activityType) {
      case 'battle_won':
        return Colors.amber;
      case 'study_session':
        return Colors.blue;
      case 'level_up':
        return Colors.purple;
      case 'achievement':
        return Colors.green;
      case 'material_shared':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  /// Get time ago text
  String getTimeAgoText() {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${(difference.inDays / 7).floor()}w ago';
  }
}

/// Group activity widget data
class GroupActivityWidgetData {
  final String groupId;
  final String groupName;
  final String groupIcon;
  final String activityType;
  final String description;
  final DateTime timestamp;
  final String? uploadedBy;
  final DateTime? scheduledFor;

  GroupActivityWidgetData({
    required this.groupId,
    required this.groupName,
    required this.groupIcon,
    required this.activityType,
    required this.description,
    required this.timestamp,
    this.uploadedBy,
    this.scheduledFor,
  });

  /// Get activity icon
  IconData getActivityIcon() {
    switch (activityType) {
      case 'material_uploaded':
        return Icons.upload_file;
      case 'session_scheduled':
        return Icons.event;
      case 'battle_created':
        return Icons.sports_esports;
      case 'member_joined':
        return Icons.person_add;
      default:
        return Icons.group;
    }
  }

  /// Get activity color
  Color getActivityColor() {
    switch (activityType) {
      case 'material_uploaded':
        return Colors.blue;
      case 'session_scheduled':
        return Colors.green;
      case 'battle_created':
        return Colors.orange;
      case 'member_joined':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}

/// Study session widget data
class StudySessionWidgetData {
  final String sessionId;
  final String groupId;
  final String groupName;
  final String subject;
  final String? topic;
  final DateTime scheduledAt;
  final int durationMinutes;
  final int participantCount;
  final bool isUserParticipant;

  StudySessionWidgetData({
    required this.sessionId,
    required this.groupId,
    required this.groupName,
    required this.subject,
    this.topic,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.participantCount,
    required this.isUserParticipant,
  });

  /// Get time until session
  String getTimeUntilSession() {
    final now = DateTime.now();
    final difference = scheduledAt.difference(now);

    if (difference.isNegative) return 'In progress';
    if (difference.inMinutes < 60) return 'In ${difference.inMinutes}m';
    if (difference.inHours < 24) return 'In ${difference.inHours}h';
    if (difference.inDays < 7) return 'In ${difference.inDays}d';
    return 'On ${scheduledAt.month}/${scheduledAt.day}';
  }

  /// Get session status color
  Color getStatusColor() {
    final now = DateTime.now();
    final difference = scheduledAt.difference(now);

    if (difference.isNegative) return Colors.green; // In progress
    if (difference.inHours < 1) return Colors.orange; // Starting soon
    return Colors.blue; // Upcoming
  }

  /// Check if session is starting soon (within 30 minutes)
  bool get isStartingSoon {
    final now = DateTime.now();
    final difference = scheduledAt.difference(now);
    return difference.inMinutes > 0 && difference.inMinutes <= 30;
  }
}

/// XP decay warning widget data
class XPDecayWarningWidgetData {
  final String subject;
  final String reason;
  final int decayAmount;
  final String urgency;
  final String recommendation;
  final int daysUntilDecay;

  XPDecayWarningWidgetData({
    required this.subject,
    required this.reason,
    required this.decayAmount,
    required this.urgency,
    required this.recommendation,
    required this.daysUntilDecay,
  });

  /// Get urgency color
  Color getUrgencyColor() {
    if (daysUntilDecay <= 1) return Colors.red;
    if (daysUntilDecay <= 3) return Colors.orange;
    return Colors.yellow;
  }

  /// Get urgency icon
  IconData getUrgencyIcon() {
    if (daysUntilDecay <= 1) return Icons.warning_amber_rounded;
    if (daysUntilDecay <= 3) return Icons.access_time;
    return Icons.schedule;
  }

  /// Get decay text
  String getDecayText() {
    if (daysUntilDecay == 0) return 'Today';
    if (daysUntilDecay == 1) return 'Tomorrow';
    return 'In $daysUntilDecay days';
  }

  /// Get percentage decay
  String getDecayPercentage() {
    return '${(decayAmount.abs())} XP';
  }
}
