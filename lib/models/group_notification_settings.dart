import 'package:cloud_firestore/cloud_firestore.dart';

/// Notification settings for a specific group
/// Each user can have different notification preferences per group
class GroupNotificationSettings {
  final String groupId;
  final String userId;
  final MuteDuration muteDuration;
  final DateTime? mutedUntil;
  final bool showPreview;
  final bool showSenderName;
  final bool onlyMentions;
  final bool onlyReplies;
  final String notificationSound;
  final bool vibrate;
  final bool showOnLockScreen;
  final NotificationPriority priority;

  const GroupNotificationSettings({
    required this.groupId,
    required this.userId,
    this.muteDuration = MuteDuration.unmuted,
    this.mutedUntil,
    this.showPreview = true,
    this.showSenderName = true,
    this.onlyMentions = false,
    this.onlyReplies = false,
    this.notificationSound = 'default',
    this.vibrate = true,
    this.showOnLockScreen = true,
    this.priority = NotificationPriority.normal,
  });

  /// Check if the group is currently muted
  bool get isMuted {
    if (mutedUntil == null) return false;
    return DateTime.now().isBefore(mutedUntil!);
  }

  /// Get human-readable mute status
  String get muteStatus {
    if (!isMuted) return 'Unmuted';

    final Duration remaining = mutedUntil!.difference(DateTime.now());

    if (remaining.inDays > 7) {
      return 'Muted forever';
    } else if (remaining.inDays >= 1) {
      return 'Muted for ${remaining.inDays} days';
    } else if (remaining.inHours >= 1) {
      return 'Muted for ${remaining.inHours} hours';
    } else {
      return 'Muted for ${remaining.inMinutes} minutes';
    }
  }

  factory GroupNotificationSettings.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return GroupNotificationSettings(
      groupId: data['groupId'] ?? '',
      userId: data['userId'] ?? '',
      muteDuration: MuteDuration.values.firstWhere(
        (d) => d.toString().split('.').last == data['muteDuration'],
        orElse: () => MuteDuration.unmuted,
      ),
      mutedUntil: data['mutedUntil'] != null
          ? (data['mutedUntil'] as Timestamp).toDate()
          : null,
      showPreview: data['showPreview'] ?? true,
      showSenderName: data['showSenderName'] ?? true,
      onlyMentions: data['onlyMentions'] ?? false,
      onlyReplies: data['onlyReplies'] ?? false,
      notificationSound: data['notificationSound'] ?? 'default',
      vibrate: data['vibrate'] ?? true,
      showOnLockScreen: data['showOnLockScreen'] ?? true,
      priority: NotificationPriority.values.firstWhere(
        (p) => p.toString().split('.').last == data['priority'],
        orElse: () => NotificationPriority.normal,
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'userId': userId,
      'muteDuration': muteDuration.toString().split('.').last,
      'mutedUntil': mutedUntil != null ? Timestamp.fromDate(mutedUntil!) : null,
      'showPreview': showPreview,
      'showSenderName': showSenderName,
      'onlyMentions': onlyMentions,
      'onlyReplies': onlyReplies,
      'notificationSound': notificationSound,
      'vibrate': vibrate,
      'showOnLockScreen': showOnLockScreen,
      'priority': priority.toString().split('.').last,
    };
  }

  GroupNotificationSettings copyWith({
    String? groupId,
    String? userId,
    MuteDuration? muteDuration,
    DateTime? mutedUntil,
    bool? showPreview,
    bool? showSenderName,
    bool? onlyMentions,
    bool? onlyReplies,
    String? notificationSound,
    bool? vibrate,
    bool? showOnLockScreen,
    NotificationPriority? priority,
  }) {
    return GroupNotificationSettings(
      groupId: groupId ?? this.groupId,
      userId: userId ?? this.userId,
      muteDuration: muteDuration ?? this.muteDuration,
      mutedUntil: mutedUntil ?? this.mutedUntil,
      showPreview: showPreview ?? this.showPreview,
      showSenderName: showSenderName ?? this.showSenderName,
      onlyMentions: onlyMentions ?? this.onlyMentions,
      onlyReplies: onlyReplies ?? this.onlyReplies,
      notificationSound: notificationSound ?? this.notificationSound,
      vibrate: vibrate ?? this.vibrate,
      showOnLockScreen: showOnLockScreen ?? this.showOnLockScreen,
      priority: priority ?? this.priority,
    );
  }
}

/// How long to mute notifications
enum MuteDuration {
  unmuted,
  oneHour,
  eightHours,
  oneWeek,
  always,
}

extension MuteDurationExtension on MuteDuration {
  String get displayName {
    switch (this) {
      case MuteDuration.unmuted:
        return 'Unmuted';
      case MuteDuration.oneHour:
        return '1 hour';
      case MuteDuration.eightHours:
        return '8 hours';
      case MuteDuration.oneWeek:
        return '1 week';
      case MuteDuration.always:
        return 'Always';
    }
  }

  Duration? get duration {
    switch (this) {
      case MuteDuration.unmuted:
        return null;
      case MuteDuration.oneHour:
        return const Duration(hours: 1);
      case MuteDuration.eightHours:
        return const Duration(hours: 8);
      case MuteDuration.oneWeek:
        return const Duration(days: 7);
      case MuteDuration.always:
        return const Duration(days: 36500); // 100 years
    }
  }
}

/// Notification priority level
enum NotificationPriority {
  low,
  normal,
  high,
}

extension NotificationPriorityExtension on NotificationPriority {
  String get displayName {
    switch (this) {
      case NotificationPriority.low:
        return 'Low';
      case NotificationPriority.normal:
        return 'Normal';
      case NotificationPriority.high:
        return 'High';
    }
  }

  String get description {
    switch (this) {
      case NotificationPriority.low:
        return 'Silent notifications, no sound or vibration';
      case NotificationPriority.normal:
        return 'Standard notifications with sound';
      case NotificationPriority.high:
        return 'Priority notifications, override Do Not Disturb';
    }
  }
}
