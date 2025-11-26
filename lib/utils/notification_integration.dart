import '../core/services/service_registry.dart';
import '../services/notifications/notification_service.dart';

/// Notification Integration Helper
///
/// This class provides helper methods to send notifications from any service.
/// It wraps the NotificationService and provides convenient methods for common use cases.
///
/// Usage:
/// ```dart
/// await NotificationIntegration.studySessionStarting(
///   userId: user.id,
///   subject: 'Mathematics',
///   sessionId: session.id,
/// );
/// ```
class NotificationIntegration {
  // ==================== STUDY NOTIFICATIONS ====================

  /// Notify user that study session is starting soon (5 minutes before)
  static Future<void> studySessionStarting({
    required String userId,
    required String subject,
    required String sessionId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📚 Study Session Starting Soon',
      body: 'Your $subject session starts in 5 minutes!',
      type: NotificationType.studySessionStarting,
      data: {'sessionId': sessionId, 'subject': subject},
      priority: NotificationPriority.high,
    );
  }

  /// Send daily study reminder to maintain streak
  static Future<void> studyStreakReminder({
    required String userId,
    required int currentStreak,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🔥 Keep Your $currentStreak-Day Streak!',
      body:
          'You haven\'t studied today. Start a session to maintain your streak!',
      type: NotificationType.studySessionReminder,
      data: {'streak': currentStreak},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user that flashcards are due for review
  static Future<void> flashcardsDue({
    required String userId,
    required int count,
    required String subjectId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🃏 Flashcards Due!',
      body:
          'You have $count flashcard${count == 1 ? '' : 's'} ready for review',
      type: NotificationType.flashcardDue,
      data: {'count': count, 'subjectId': subjectId},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user that a new quiz is available
  static Future<void> quizAvailable({
    required String userId,
    required String quizTitle,
    required String quizId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '✍️ New Quiz Available',
      body: 'Time to test your knowledge: $quizTitle',
      type: NotificationType.quizAvailable,
      data: {'quizId': quizId, 'quizTitle': quizTitle},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user that spaced repetition reviews are due (Phase 3 Enhancement #9)
  static Future<void> spacedRepetitionReview({
    required String userId,
    required int reviewCount,
    int weakSpotsCount = 0,
  }) async {
    String body =
        'You have $reviewCount item${reviewCount == 1 ? '' : 's'} ready for review';
    if (weakSpotsCount > 0) {
      body +=
          ' (including $weakSpotsCount weak spot${weakSpotsCount == 1 ? '' : 's'})';
    }

    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🧠 Time to Review!',
      body: body,
      type: NotificationType.flashcardDue, // Reuse flashcard type for review
      data: {
        'reviewCount': reviewCount,
        'weakSpotsCount': weakSpotsCount,
        'reviewType': 'spaced_repetition'
      },
      priority: weakSpotsCount > 0
          ? NotificationPriority.high
          : NotificationPriority.normal,
    );
  }

  // ==================== SOCIAL NOTIFICATIONS ====================

  /// Notify user of achievement unlock
  static Future<void> achievementUnlocked({
    required String userId,
    required String achievementName,
    required String achievementId,
    String? description,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🏆 Achievement Unlocked!',
      body: achievementName + (description != null ? '\n$description' : ''),
      type: NotificationType.achievementUnlocked,
      data: {'achievementId': achievementId, 'name': achievementName},
      priority: NotificationPriority.high,
    );
  }

  /// Notify user of level up
  static Future<void> levelUp({
    required String userId,
    required int newLevel,
    int? xpEarned,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '⭐ Level Up!',
      body: 'Congratulations! You reached level $newLevel',
      type: NotificationType.levelUp,
      data: {'level': newLevel, 'xp': xpEarned},
      priority: NotificationPriority.high,
    );
  }

  /// Notify user of friend request
  static Future<void> friendRequest({
    required String userId,
    required String fromUserName,
    required String fromUserId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '👋 New Friend Request',
      body: '$fromUserName wants to connect with you!',
      type: NotificationType.friendRequest,
      data: {'userId': fromUserId, 'userName': fromUserName},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user of leaderboard position change
  static Future<void> leaderboardUpdate({
    required String userId,
    required int newPosition,
    required int oldPosition,
  }) async {
    final moved = oldPosition - newPosition;
    final direction = moved > 0 ? 'up' : 'down';

    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📊 Leaderboard Update',
      body:
          'You moved $direction ${moved.abs()} position${moved.abs() == 1 ? '' : 's'} to #$newPosition!',
      type: NotificationType.leaderboardUpdate,
      data: {'position': newPosition, 'previousPosition': oldPosition},
      priority:
          moved > 0 ? NotificationPriority.high : NotificationPriority.normal,
    );
  }

  // ==================== MESSAGE NOTIFICATIONS ====================

  /// Notify user of direct message
  static Future<void> directMessage({
    required String userId,
    required String senderName,
    required String messageContent,
    required String chatId,
    required String messageId,
    bool isMention = false,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: isMention ? '@ Mention from $senderName' : senderName,
      body: messageContent,
      type: isMention
          ? NotificationType.directMention
          : NotificationType.directMessage,
      data: {
        'chatId': chatId,
        'messageId': messageId,
        'senderId': userId,
      },
      priority:
          isMention ? NotificationPriority.high : NotificationPriority.normal,
    );
  }

  /// Notify user of group message (handled by advanced_group_provider)
  /// This method is kept for API consistency but group notifications
  /// are already implemented in lib/providers/groups/advanced_group_provider.dart
  static Future<void> groupMessage({
    required String userId,
    required String groupName,
    required String senderName,
    required String messageContent,
    required String groupId,
    required String messageId,
    bool isMention = false,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: isMention ? '@ Mention in $groupName' : groupName,
      body: '$senderName: $messageContent',
      type: isMention
          ? NotificationType.groupMention
          : NotificationType.groupMessage,
      data: {
        'groupId': groupId,
        'messageId': messageId,
        'senderId': userId,
      },
      priority:
          isMention ? NotificationPriority.high : NotificationPriority.normal,
    );
  }

  // ==================== GROUP NOTIFICATIONS ====================

  /// Notify user of group invite (handled by advanced_group_provider)
  static Future<void> groupInvite({
    required String userId,
    required String groupName,
    required String groupId,
    required String inviterName,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📨 Group Invitation',
      body: '$inviterName invited you to join $groupName',
      type: NotificationType.groupInvite,
      data: {'groupId': groupId, 'groupName': groupName},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user that they joined a group
  static Future<void> groupJoined({
    required String userId,
    required String groupName,
    required String groupId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🎉 Welcome to $groupName',
      body: 'You\'ve successfully joined the group!',
      type: NotificationType.groupJoined,
      data: {'groupId': groupId, 'groupName': groupName},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify group members that someone joined
  static Future<void> groupMemberJoined({
    required String userId,
    required String memberName,
    required String groupName,
    required String groupId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '👥 New Member',
      body: '$memberName joined $groupName',
      type: NotificationType.groupMemberJoined,
      data: {'groupId': groupId, 'memberName': memberName},
      priority: NotificationPriority.low,
    );
  }

  /// Notify group members that someone left
  static Future<void> groupMemberLeft({
    required String userId,
    required String memberName,
    required String groupName,
    required String groupId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '👋 Member Left',
      body: '$memberName left $groupName',
      type: NotificationType.groupMemberLeft,
      data: {'groupId': groupId, 'memberName': memberName},
      priority: NotificationPriority.low,
    );
  }

  /// Notify user of role change in group
  static Future<void> groupRoleChanged({
    required String userId,
    required String newRole,
    required String groupName,
    required String groupId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '⭐ Role Updated',
      body: 'You are now a $newRole in $groupName',
      type: NotificationType.groupRoleChanged,
      data: {'groupId': groupId, 'role': newRole},
      priority: NotificationPriority.normal,
    );
  }

  // ==================== CONTENT NOTIFICATIONS ====================

  /// Notify user that a document was shared
  static Future<void> documentShared({
    required String userId,
    required String documentTitle,
    required String documentId,
    required String sharedBy,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📄 Document Shared',
      body: '$sharedBy shared "$documentTitle" with you',
      type: NotificationType.documentShared,
      data: {'documentId': documentId, 'documentTitle': documentTitle},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user that a poll was created
  static Future<void> pollCreated({
    required String userId,
    required String pollQuestion,
    required String pollId,
    required String groupId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📊 New Poll',
      body: pollQuestion,
      type: NotificationType.pollCreated,
      data: {'pollId': pollId, 'groupId': groupId},
      priority: NotificationPriority.low,
    );
  }

  /// Notify user that an event was created
  static Future<void> eventCreated({
    required String userId,
    required String eventTitle,
    required String eventId,
    required DateTime eventDate,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📅 New Event',
      body: '$eventTitle scheduled for ${_formatDate(eventDate)}',
      type: NotificationType.eventCreated,
      data: {'eventId': eventId, 'eventTitle': eventTitle},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user of upcoming event
  static Future<void> eventReminder({
    required String userId,
    required String eventTitle,
    required String eventId,
    required DateTime eventDate,
    required Duration timeUntil,
  }) async {
    final timeStr = timeUntil.inHours >= 24
        ? '${timeUntil.inDays} day${timeUntil.inDays == 1 ? '' : 's'}'
        : '${timeUntil.inHours} hour${timeUntil.inHours == 1 ? '' : 's'}';

    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '⏰ Event Reminder',
      body: '$eventTitle starts in $timeStr',
      type: NotificationType.eventReminder,
      data: {'eventId': eventId, 'eventTitle': eventTitle},
      priority: NotificationPriority.high,
    );
  }

  // ==================== AI NOTIFICATIONS ====================

  /// Notify user that AI tutor is ready
  static Future<void> aiTutorReady({
    required String userId,
    required String topic,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🤖 AI Tutor Ready',
      body:
          'Your AI tutor for $topic has finished preparing personalized content',
      type: NotificationType.aiTutorReady,
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user of AI insight
  static Future<void> aiInsightAvailable({
    required String userId,
    required String insightTitle,
    required String insightId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '💡 New AI Insight',
      body: insightTitle,
      type: NotificationType.aiInsightAvailable,
      data: {'insightId': insightId},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user of AI suggestion
  static Future<void> aiSuggestion({
    required String userId,
    required String suggestionText,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🎯 AI Suggestion',
      body: suggestionText,
      type: NotificationType.aiSuggestion,
      priority: NotificationPriority.low,
    );
  }

  // AI Generation notifications (helpers already exist in NotificationService)
  // Just re-export them for consistency:

  /// Notify that image generation started
  static Future<void> aiGenerationStarted(String type) async {
    await NotificationService.notifyGenerationStarted(type);
  }

  /// Notify that image was generated
  static Future<void> aiImageGenerated(String imagePath) async {
    await NotificationService.notifyImageGenerated(imagePath);
  }

  /// Notify that video was generated
  static Future<void> aiVideoGenerated(String videoPath) async {
    await NotificationService.notifyVideoGenerated(videoPath);
  }

  /// Notify that generation failed
  static Future<void> aiGenerationError(String error) async {
    await NotificationService.notifyGenerationError(error);
  }

  // ==================== SYSTEM NOTIFICATIONS ====================

  /// Notify user of app update
  static Future<void> systemUpdate({
    required String userId,
    required String version,
    required String whatsNew,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🆕 Update Available',
      body: 'FLAIRE $version is ready to install. $whatsNew',
      type: NotificationType.systemUpdate,
      priority: NotificationPriority.normal,
    );
  }

  // ==================== MARKETPLACE NOTIFICATIONS ====================

  /// Notify creator that item was published
  static Future<void> itemPublished({
    required String creatorId,
    required String itemId,
    required String itemTitle,
    required String itemType,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: creatorId,
      title: '✅ Item Published',
      body:
          'Your ${itemType == 'note' ? 'note' : 'deck'} "$itemTitle" is now live!',
      type: NotificationType.itemPublished,
      data: {'itemId': itemId, 'itemType': itemType},
      priority: NotificationPriority.high,
    );
  }

  /// Notify creator of item purchase
  static Future<void> itemPurchased({
    required String creatorId,
    required String buyerName,
    required String itemTitle,
    required int lpEarned,
    required String itemId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: creatorId,
      title: '💰 Item Purchased!',
      body: '$buyerName bought "$itemTitle" - You earned $lpEarned LP!',
      type: NotificationType.itemPurchased,
      data: {'itemId': itemId, 'lpEarned': lpEarned.toString()},
      priority: NotificationPriority.high,
    );
  }

  /// Notify buyer of successful unlock
  static Future<void> itemUnlocked({
    required String buyerId,
    required String itemTitle,
    required String itemId,
    required int lpSpent,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: buyerId,
      title: '🎉 Item Unlocked!',
      body: 'You can now access "$itemTitle" ($lpSpent LP)',
      type: NotificationType.itemUnlocked,
      data: {'itemId': itemId, 'lpSpent': lpSpent.toString()},
      priority: NotificationPriority.high,
    );
  }

  /// Notify creator of new comment
  static Future<void> itemComment({
    required String creatorId,
    required String commenterName,
    required String itemTitle,
    required String commentText,
    required String itemId,
  }) async {
    final shortComment = commentText.length > 50
        ? '${commentText.substring(0, 50)}...'
        : commentText;
    await ServiceRegistry.sendNotification(
      userId: creatorId,
      title: '💬 New Comment',
      body: '$commenterName on "$itemTitle": $shortComment',
      type: NotificationType.itemComment,
      data: {'itemId': itemId},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify creator of new rating
  static Future<void> itemRating({
    required String creatorId,
    required String reviewerName,
    required String itemTitle,
    required double rating,
    required String itemId,
  }) async {
    final stars = '⭐' * rating.round();
    await ServiceRegistry.sendNotification(
      userId: creatorId,
      title: '⭐ New Rating!',
      body: '$reviewerName rated "$itemTitle" $stars',
      type: NotificationType.itemRating,
      data: {'itemId': itemId, 'rating': rating.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify user of version update
  static Future<void> itemVersionUpdate({
    required String userId,
    required String itemTitle,
    required int newVersion,
    required String changelog,
    required String itemId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🆕 Update Available',
      body: '"$itemTitle" v$newVersion: $changelog',
      type: NotificationType.itemVersionUpdate,
      data: {'itemId': itemId, 'version': newVersion.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify revenue milestone reached
  static Future<void> revenueMilestone({
    required String creatorId,
    required int milestone,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: creatorId,
      title: '🎉 Milestone Reached!',
      body: 'You\'ve earned $milestone LP from marketplace sales!',
      type: NotificationType.revenueMilestone,
      data: {'milestone': milestone.toString()},
      priority: NotificationPriority.high,
    );
  }

  // ==================== HELPER METHODS ====================

  /// Format date for notifications
  static String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = date.difference(now);

    if (diff.inDays == 0) {
      return 'today at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'tomorrow at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays < 7) {
      final weekday =
          ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];
      return '$weekday at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else {
      return '${date.day}/${date.month} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }
  }
}
