// FLAIRE Service Notification Integration
//
// This file contains extensions and methods to integrate notifications
// into all major services. Import this in each service file to add
// notification support.

import '../utils/notification_integration.dart';

/// StudyService Notification Integration
class StudyServiceNotifications {
  /// Schedule notification for study session starting soon
  static Future<void> scheduleSessionReminder({
    required String userId,
    required String subject,
    required String sessionId,
    required DateTime sessionTime,
  }) async {
    final now = DateTime.now();
    final difference = sessionTime.difference(now);

    // Schedule notification 5 minutes before session
    if (difference.inMinutes > 5) {
      // In a real implementation, you'd use a background scheduler
      // For now, we'll send immediately if within 5 minutes
      if (difference.inMinutes <= 5) {
        await NotificationIntegration.studySessionStarting(
          userId: userId,
          subject: subject,
          sessionId: sessionId,
        );
      }
    }
  }

  /// Send daily study streak reminder
  static Future<void> sendStreakReminder({
    required String userId,
    required int currentStreak,
  }) async {
    await NotificationIntegration.studyStreakReminder(
      userId: userId,
      currentStreak: currentStreak,
    );
  }
}

/// FlashcardService Notification Integration
class FlashcardServiceNotifications {
  /// Notify user of due flashcards
  static Future<void> notifyDueCards({
    required String userId,
    required int count,
    required String subjectId,
  }) async {
    if (count > 0) {
      await NotificationIntegration.flashcardsDue(
        userId: userId,
        count: count,
        subjectId: subjectId,
      );
    }
  }
}

/// AchievementService Notification Integration
class AchievementServiceNotifications {
  /// Notify achievement unlock
  static Future<void> notifyUnlock({
    required String userId,
    required String achievementName,
    required String achievementId,
    String? description,
  }) async {
    await NotificationIntegration.achievementUnlocked(
      userId: userId,
      achievementName: achievementName,
      achievementId: achievementId,
      description: description,
    );
  }

  /// Notify level up
  static Future<void> notifyLevelUp({
    required String userId,
    required int newLevel,
    int? xpEarned,
  }) async {
    await NotificationIntegration.levelUp(
      userId: userId,
      newLevel: newLevel,
      xpEarned: xpEarned,
    );
  }
}

/// SocialService Notification Integration
class SocialServiceNotifications {
  /// Notify friend request
  static Future<void> notifyFriendRequest({
    required String userId,
    required String fromUserName,
    required String fromUserId,
  }) async {
    await NotificationIntegration.friendRequest(
      userId: userId,
      fromUserName: fromUserName,
      fromUserId: fromUserId,
    );
  }

  /// Notify direct message
  static Future<void> notifyMessage({
    required String userId,
    required String senderName,
    required String messageContent,
    required String chatId,
    required String messageId,
    bool isMention = false,
  }) async {
    await NotificationIntegration.directMessage(
      userId: userId,
      senderName: senderName,
      messageContent: messageContent,
      chatId: chatId,
      messageId: messageId,
      isMention: isMention,
    );
  }
}

/// ExamService Notification Integration
class ExamServiceNotifications {
  /// Notify quiz available
  static Future<void> notifyQuizAvailable({
    required String userId,
    required String quizTitle,
    required String quizId,
  }) async {
    await NotificationIntegration.quizAvailable(
      userId: userId,
      quizTitle: quizTitle,
      quizId: quizId,
    );
  }
}

/// AIService Notification Integration
class AIServiceNotifications {
  /// Notify AI tutor ready
  static Future<void> notifyTutorReady({
    required String userId,
    required String topic,
  }) async {
    await NotificationIntegration.aiTutorReady(
      userId: userId,
      topic: topic,
    );
  }

  /// Notify AI insight available
  static Future<void> notifyInsight({
    required String userId,
    required String insightTitle,
    required String insightId,
  }) async {
    await NotificationIntegration.aiInsightAvailable(
      userId: userId,
      insightTitle: insightTitle,
      insightId: insightId,
    );
  }

  /// Notify image generation
  static Future<void> notifyImageGenerated(String imagePath) async {
    await NotificationIntegration.aiImageGenerated(imagePath);
  }

  /// Notify video generation
  static Future<void> notifyVideoGenerated(String videoPath) async {
    await NotificationIntegration.aiVideoGenerated(videoPath);
  }

  /// Notify generation started
  static Future<void> notifyGenerationStarted(String type) async {
    await NotificationIntegration.aiGenerationStarted(type);
  }

  /// Notify generation error
  static Future<void> notifyGenerationError(String error) async {
    await NotificationIntegration.aiGenerationError(error);
  }
}
