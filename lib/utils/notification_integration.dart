import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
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

  /// Notify user that their friend request was accepted
  static Future<void> friendRequestAccepted({
    required String userId,
    required String friendName,
    required String friendId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🎉 Friend Request Accepted!',
      body: '$friendName accepted your friend request!',
      type: NotificationType.friendRequestAccepted,
      data: {'userId': friendId, 'userName': friendName},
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

  /// Notify user they received a group invite
  static Future<void> groupInviteReceived({
    required String userId,
    required String groupName,
    required String groupId,
    required String inviterId,
    String? inviterName,
  }) async {
    // Fetch inviter's name if not provided
    String inviterDisplayName = inviterName ?? 'Someone';
    if (inviterName == null) {
      try {
        final inviterDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(inviterId)
            .get();
        if (inviterDoc.exists) {
          final inviterData = inviterDoc.data() as Map<String, dynamic>;
          inviterDisplayName = inviterData['username'] ??
              inviterData['displayName'] ??
              'Someone';
        }
      } catch (e) {
        debugPrint('Failed to fetch inviter name: $e');
      }
    }

    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📨 Group Invitation',
      body: '$inviterDisplayName invited you to join $groupName',
      type: NotificationType.groupInvite,
      data: {
        'groupId': groupId,
        'inviterId': inviterId,
        'inviterName': inviterDisplayName,
        'action': 'groupInvite',
      },
      priority: NotificationPriority.normal,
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

  // ==================== BATTLES & TOURNAMENTS ====================

  /// Notify user of battle invitation
  static Future<void> battleInvite({
    required String recipientId,
    required String challengerName,
    required String battleId,
    required String battleMode,
    String? subject,
  }) async {
    final subjectText = subject != null ? ' on $subject' : '';
    await ServiceRegistry.sendNotification(
      userId: recipientId,
      title: '⚔️ Battle Challenge!',
      body:
          '$challengerName challenged you to a $battleMode battle$subjectText!',
      type: NotificationType.battleInvite,
      data: {'battleId': battleId, 'mode': battleMode},
      priority: NotificationPriority.high,
    );
  }

  /// Notify challenger that invite was accepted
  static Future<void> battleInviteAccepted({
    required String challengerId,
    required String opponentName,
    required String battleId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: challengerId,
      title: '✅ Challenge Accepted!',
      body: '$opponentName accepted your battle challenge! Get ready!',
      type: NotificationType.battleInviteAccepted,
      data: {'battleId': battleId},
      priority: NotificationPriority.high,
    );
  }

  /// Notify challenger that invite was declined
  static Future<void> battleInviteDeclined({
    required String challengerId,
    required String opponentName,
    required String battleId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: challengerId,
      title: '❌ Challenge Declined',
      body: '$opponentName declined your battle challenge.',
      type: NotificationType.battleInviteDeclined,
      data: {'battleId': battleId},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify both players that battle has started
  static Future<void> battleStarted({
    required String userId,
    required String opponentName,
    required String battleId,
    required String battleMode,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🎮 Battle Started!',
      body: 'Your $battleMode battle against $opponentName has begun!',
      type: NotificationType.battleStarted,
      data: {'battleId': battleId, 'mode': battleMode},
      priority: NotificationPriority.high,
    );
  }

  /// Notify battle ended
  static Future<void> battleEnded({
    required String userId,
    required String battleId,
    required int yourScore,
    required int opponentScore,
    required String opponentName,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🏁 Battle Complete!',
      body: 'Final Score: You $yourScore - $opponentScore $opponentName',
      type: NotificationType.battleEnded,
      data: {'battleId': battleId},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify winner of battle
  static Future<void> battleWon({
    required String winnerId,
    required String loserName,
    required String battleId,
    required int xpEarned,
    required int lpEarned,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: winnerId,
      title: '🏆 Victory!',
      body: 'You defeated $loserName! +$xpEarned XP, +$lpEarned LP',
      type: NotificationType.battleWon,
      data: {
        'battleId': battleId,
        'xp': xpEarned.toString(),
        'lp': lpEarned.toString()
      },
      priority: NotificationPriority.high,
    );
  }

  /// Notify loser of battle
  static Future<void> battleLost({
    required String loserId,
    required String winnerName,
    required String battleId,
    required int xpEarned,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: loserId,
      title: '💪 Good Fight!',
      body: '$winnerName won, but you earned +$xpEarned XP for participating!',
      type: NotificationType.battleLost,
      data: {'battleId': battleId, 'xp': xpEarned.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify battle tied
  static Future<void> battleTied({
    required String userId,
    required String opponentName,
    required String battleId,
    required int xpEarned,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🤝 It\'s a Tie!',
      body: 'You and $opponentName tied! +$xpEarned XP each!',
      type: NotificationType.battleTied,
      data: {'battleId': battleId, 'xp': xpEarned.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify rematch request
  static Future<void> battleRematchRequested({
    required String recipientId,
    required String challengerName,
    required String battleId,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: recipientId,
      title: '🔄 Rematch Request!',
      body: '$challengerName wants a rematch! Accept the challenge?',
      type: NotificationType.battleRematchRequested,
      data: {'battleId': battleId},
      priority: NotificationPriority.high,
    );
  }

  /// Notify tournament created
  static Future<void> tournamentCreated({
    required String userId,
    required String tournamentName,
    required String tournamentId,
    required DateTime startTime,
    required int participantCount,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🏟️ Tournament Created!',
      body:
          '"$tournamentName" starts ${_formatDate(startTime)} with $participantCount players!',
      type: NotificationType.tournamentCreated,
      data: {'tournamentId': tournamentId},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify tournament starting soon
  static Future<void> tournamentStarting({
    required String userId,
    required String tournamentName,
    required String tournamentId,
    required int minutesUntilStart,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '⏰ Tournament Starting Soon!',
      body: '"$tournamentName" begins in $minutesUntilStart minutes!',
      type: NotificationType.tournamentStarting,
      data: {'tournamentId': tournamentId},
      priority: NotificationPriority.high,
    );
  }

  /// Notify round started
  static Future<void> tournamentRoundStarted({
    required String userId,
    required String tournamentName,
    required String tournamentId,
    required int roundNumber,
    required String opponentName,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🎯 Round $roundNumber Started!',
      body: '"$tournamentName" - Your opponent is $opponentName!',
      type: NotificationType.tournamentRoundStarted,
      data: {'tournamentId': tournamentId, 'round': roundNumber.toString()},
      priority: NotificationPriority.high,
    );
  }

  /// Notify eliminated from tournament
  static Future<void> tournamentEliminated({
    required String userId,
    required String tournamentName,
    required String tournamentId,
    required int placement,
    required int xpEarned,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '💫 Tournament Over',
      body: 'You placed #$placement in "$tournamentName"! +$xpEarned XP',
      type: NotificationType.tournamentEliminated,
      data: {'tournamentId': tournamentId, 'placement': placement.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify tournament won
  static Future<void> tournamentWon({
    required String userId,
    required String tournamentName,
    required String tournamentId,
    required int xpEarned,
    required int lpEarned,
    String? trophyName,
  }) async {
    final trophy = trophyName != null ? ' Earned: $trophyName 🏆' : '';
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '👑 Tournament Champion!',
      body: 'You won "$tournamentName"! +$xpEarned XP, +$lpEarned LP$trophy',
      type: NotificationType.tournamentWon,
      data: {'tournamentId': tournamentId, 'xp': xpEarned.toString()},
      priority: NotificationPriority.critical,
    );
  }

  // ==================== GAMIFICATION & XP ====================

  /// Notify XP earned
  static Future<void> xpEarned({
    required String userId,
    required int amount,
    required String source,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '✨ XP Earned!',
      body: '+$amount XP from $source',
      type: NotificationType.xpEarned,
      data: {'amount': amount.toString(), 'source': source},
      priority: NotificationPriority.low,
    );
  }

  /// Notify XP milestone reached
  static Future<void> xpMilestone({
    required String userId,
    required int totalXp,
    required int milestone,
    String? reward,
  }) async {
    final rewardText = reward != null ? ' Reward: $reward' : '';
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🌟 XP Milestone!',
      body: 'You\'ve reached $milestone XP!$rewardText',
      type: NotificationType.xpMilestone,
      data: {'totalXp': totalXp.toString(), 'milestone': milestone.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify streak achieved
  static Future<void> streakAchieved({
    required String userId,
    required int streakDays,
    required int bonusXp,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🔥 $streakDays Day Streak!',
      body: 'Keep it going! +$bonusXp bonus XP!',
      type: NotificationType.streakAchieved,
      data: {'streak': streakDays.toString(), 'bonusXp': bonusXp.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify streak at risk
  static Future<void> streakAtRisk({
    required String userId,
    required int currentStreak,
    required int hoursRemaining,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '⚠️ Streak at Risk!',
      body:
          'Your $currentStreak day streak ends in $hoursRemaining hours! Study now!',
      type: NotificationType.streakAtRisk,
      data: {
        'streak': currentStreak.toString(),
        'hoursRemaining': hoursRemaining.toString()
      },
      priority: NotificationPriority.high,
    );
  }

  /// Notify streak lost
  static Future<void> streakLost({
    required String userId,
    required int previousStreak,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '💔 Streak Lost',
      body: 'Your $previousStreak day streak has ended. Start a new one today!',
      type: NotificationType.streakLost,
      data: {'previousStreak': previousStreak.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify daily reward available
  static Future<void> dailyRewardAvailable({
    required String userId,
    required int dayNumber,
    required String rewardPreview,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🎁 Daily Reward Ready!',
      body: 'Day $dayNumber reward: $rewardPreview - Claim it now!',
      type: NotificationType.dailyRewardAvailable,
      data: {'day': dayNumber.toString()},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify daily reward claimed
  static Future<void> dailyRewardClaimed({
    required String userId,
    required int dayNumber,
    required String rewardDescription,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '✅ Reward Claimed!',
      body: 'Day $dayNumber: $rewardDescription',
      type: NotificationType.dailyRewardClaimed,
      data: {'day': dayNumber.toString()},
      priority: NotificationPriority.low,
    );
  }

  /// Notify weekly challenge
  static Future<void> weeklyChallenge({
    required String userId,
    required String challengeName,
    required String challengeId,
    required String reward,
    required int daysRemaining,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📅 Weekly Challenge!',
      body: '"$challengeName" - Reward: $reward ($daysRemaining days left)',
      type: NotificationType.weeklyChallenge,
      data: {'challengeId': challengeId},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify weekly challenge complete
  static Future<void> weeklyChallengeComplete({
    required String userId,
    required String challengeName,
    required String challengeId,
    required int xpEarned,
    required int lpEarned,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🎊 Challenge Complete!',
      body: '"$challengeName" done! +$xpEarned XP, +$lpEarned LP',
      type: NotificationType.weeklyChallengeComplete,
      data: {'challengeId': challengeId},
      priority: NotificationPriority.high,
    );
  }

  /// Notify quest assigned
  static Future<void> questAssigned({
    required String userId,
    required String questName,
    required String questId,
    required String questDescription,
    required int xpReward,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📜 New Quest!',
      body: '"$questName": $questDescription (+$xpReward XP)',
      type: NotificationType.questAssigned,
      data: {'questId': questId},
      priority: NotificationPriority.normal,
    );
  }

  /// Notify quest progress
  static Future<void> questProgress({
    required String userId,
    required String questName,
    required String questId,
    required int currentProgress,
    required int targetProgress,
  }) async {
    final percentage = ((currentProgress / targetProgress) * 100).round();
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '📊 Quest Progress!',
      body: '"$questName": $currentProgress/$targetProgress ($percentage%)',
      type: NotificationType.questProgress,
      data: {'questId': questId, 'progress': currentProgress.toString()},
      priority: NotificationPriority.low,
    );
  }

  /// Notify quest completed
  static Future<void> questCompleted({
    required String userId,
    required String questName,
    required String questId,
    required int xpEarned,
    String? bonusReward,
  }) async {
    final bonus = bonusReward != null ? ' + $bonusReward' : '';
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '✅ Quest Complete!',
      body: '"$questName" finished! +$xpEarned XP$bonus',
      type: NotificationType.questCompleted,
      data: {'questId': questId},
      priority: NotificationPriority.high,
    );
  }

  /// Notify badge earned
  static Future<void> badgeEarned({
    required String userId,
    required String badgeName,
    required String badgeId,
    required String badgeDescription,
    String? badgeRarity,
  }) async {
    final rarity = badgeRarity != null ? ' ($badgeRarity)' : '';
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🏅 Badge Earned!',
      body: '$badgeName$rarity: $badgeDescription',
      type: NotificationType.badgeEarned,
      data: {'badgeId': badgeId},
      priority: NotificationPriority.high,
    );
  }

  /// Notify rank up
  static Future<void> rankUp({
    required String userId,
    required String newRank,
    required String previousRank,
    required int newRankTier,
    String? perks,
  }) async {
    final perksText = perks != null ? ' New perks: $perks' : '';
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '⬆️ Rank Up!',
      body: '$previousRank → $newRank!$perksText',
      type: NotificationType.rankUp,
      data: {'rank': newRank, 'tier': newRankTier.toString()},
      priority: NotificationPriority.high,
    );
  }

  /// Notify season reward
  static Future<void> seasonReward({
    required String userId,
    required String seasonName,
    required int finalRank,
    required String reward,
    required int xpEarned,
  }) async {
    await ServiceRegistry.sendNotification(
      userId: userId,
      title: '🏆 Season Rewards!',
      body:
          '$seasonName ended! Rank #$finalRank, Reward: $reward (+$xpEarned XP)',
      type: NotificationType.seasonReward,
      data: {'season': seasonName, 'rank': finalRank.toString()},
      priority: NotificationPriority.critical,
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
