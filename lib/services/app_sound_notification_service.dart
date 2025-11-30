import 'sounds/sound_manager.dart';
import 'notifications/notification_service.dart';
import 'sound_service.dart';
import '../utils/logger.dart';

/// 🔊 App Sound & Notification Service
///
/// Central service that handles ALL sounds and notifications throughout the app.
/// This ensures consistent sound/notification behavior across all features.
///
/// Usage:
/// ```dart
/// await AppSoundNotificationService.instance.onPurchaseComplete(itemName: 'Flashcard Deck');
/// await AppSoundNotificationService.instance.onAchievementUnlocked(achievementName: 'First Purchase');
/// ```

class AppSoundNotificationService {
  static final AppSoundNotificationService instance =
      AppSoundNotificationService._();
  AppSoundNotificationService._();

  final SoundManager _soundManager = SoundManager.instance;
  final SoundService _soundService = SoundService();
  bool _initialized = false;

  /// Initialize the service
  Future<void> initialize() async {
    if (_initialized) return;

    await _soundManager.initialize();
    await _soundService.initialize();
    _initialized = true;
    Logger.info('🔊 AppSoundNotificationService initialized');
  }

  // ============================================================================
  // 🛒 MARKETPLACE SOUNDS & NOTIFICATIONS
  // ============================================================================

  /// When user adds item to cart
  Future<void> onAddToCart({required String itemName}) async {
    await _soundManager.playSound(SoundEvent.success);
    Logger.info('🛒 Sound: Added to cart - $itemName');
  }

  /// When user removes item from cart
  Future<void> onRemoveFromCart({required String itemName}) async {
    await _soundManager.playSound(SoundEvent.buttonPress);
    Logger.info('🛒 Sound: Removed from cart - $itemName');
  }

  /// When user adds item to wishlist
  Future<void> onAddToWishlist({required String itemName}) async {
    await _soundManager.playSound(SoundEvent.success);
    await NotificationService.sendNotification(
      userId: '',
      title: 'Added to Wishlist',
      body: '$itemName has been added to your wishlist',
      type: NotificationType.itemWishlisted,
    );
    Logger.info('❤️ Sound: Added to wishlist - $itemName');
  }

  /// When user removes item from wishlist
  Future<void> onRemoveFromWishlist({required String itemName}) async {
    await _soundManager.playSound(SoundEvent.buttonPress);
    Logger.info('❤️ Sound: Removed from wishlist - $itemName');
  }

  /// When user completes a purchase
  Future<void> onPurchaseComplete({
    required String itemName,
    required String userId,
    int? lpSpent,
  }) async {
    await _soundManager.playSound(SoundEvent.achievementUnlocked);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Purchase Complete! 🎉',
      body:
          'You\'ve successfully purchased $itemName${lpSpent != null ? ' for $lpSpent LP' : ''}',
      type: NotificationType.itemPurchased,
    );
    Logger.info('💰 Sound: Purchase complete - $itemName');
  }

  /// When user completes cart checkout (multiple items)
  Future<void> onCheckoutComplete({
    required String userId,
    required int itemCount,
    required int totalSpent,
  }) async {
    await _soundManager.playSound(SoundEvent.achievementUnlocked);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Checkout Complete! 🛒🎉',
      body: 'You\'ve purchased $itemCount items for $totalSpent LP',
      type: NotificationType.itemPurchased,
    );
    Logger.info(
        '🛒 Sound: Checkout complete - $itemCount items, $totalSpent LP');
  }

  /// When creator receives a sale
  Future<void> onSaleReceived({
    required String creatorId,
    required String itemName,
    required String buyerName,
    int? lpEarned,
  }) async {
    await NotificationService.sendNotification(
      userId: creatorId,
      title: 'New Sale! 💰',
      body:
          '$buyerName purchased your $itemName${lpEarned != null ? ' (+$lpEarned LP)' : ''}',
      type: NotificationType.itemPurchased,
      priority: NotificationPriority.high,
    );
    Logger.info('💰 Notification: Sale received for $itemName');
  }

  /// When item gets a new rating
  Future<void> onItemRated({
    required String creatorId,
    required String itemName,
    required int rating,
    required String reviewerName,
  }) async {
    await NotificationService.sendNotification(
      userId: creatorId,
      title: 'New Rating ⭐',
      body: '$reviewerName rated your $itemName $rating stars',
      type: NotificationType.itemRating,
    );
  }

  /// When item gets a new comment
  Future<void> onItemComment({
    required String creatorId,
    required String itemName,
    required String commenterName,
  }) async {
    await NotificationService.sendNotification(
      userId: creatorId,
      title: 'New Comment 💬',
      body: '$commenterName commented on your $itemName',
      type: NotificationType.itemComment,
    );
  }

  /// When item is followed
  Future<void> onItemFollowed({
    required String creatorId,
    required String itemName,
    required String followerName,
  }) async {
    await NotificationService.sendNotification(
      userId: creatorId,
      title: 'New Follower 👀',
      body: '$followerName is now following your $itemName',
      type: NotificationType.itemFollowed,
    );
  }

  /// When item becomes trending
  Future<void> onItemTrending({
    required String creatorId,
    required String itemName,
  }) async {
    await _soundManager.playSound(SoundEvent.achievementUnlocked);
    await NotificationService.sendNotification(
      userId: creatorId,
      title: 'Your Item is Trending! 🔥',
      body: '$itemName is now trending in the marketplace',
      type: NotificationType.itemTrending,
      priority: NotificationPriority.high,
    );
  }

  // ============================================================================
  // 📚 STUDY & FLASHCARD SOUNDS
  // ============================================================================

  /// When flashcard is flipped
  Future<void> onFlashcardFlip() async {
    await _soundManager.playSound(SoundEvent.flashcardFlip);
  }

  /// When answer is correct
  Future<void> onCorrectAnswer() async {
    await _soundManager.playSound(SoundEvent.flashcardCorrect);
  }

  /// When answer is wrong
  Future<void> onWrongAnswer() async {
    await _soundManager.playSound(SoundEvent.flashcardWrong);
  }

  /// When study session starts
  Future<void> onStudySessionStart({
    required String userId,
    String? deckName,
  }) async {
    await _soundManager.playSound(SoundEvent.studySessionStarted);
    Logger.info(
        '📚 Sound: Study session started${deckName != null ? ' - $deckName' : ''}');
  }

  /// When study session completes
  Future<void> onStudySessionComplete({
    required String userId,
    required int cardsStudied,
    required int correctAnswers,
    int? xpEarned,
  }) async {
    await _soundManager.playSound(SoundEvent.studySessionCompleted);
    final accuracy = cardsStudied > 0
        ? ((correctAnswers / cardsStudied) * 100).toStringAsFixed(0)
        : '0';
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Session Complete! 🎉',
      body:
          'You studied $cardsStudied cards with $accuracy% accuracy${xpEarned != null ? ' (+$xpEarned XP)' : ''}',
      type: NotificationType.studySessionReminder,
    );
  }

  /// When flashcard is due for review
  Future<void> onFlashcardDue({
    required String userId,
    required int dueCount,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Flashcards Due 📚',
      body: 'You have $dueCount flashcards ready for review',
      type: NotificationType.flashcardDue,
    );
  }

  /// Timer tick sound (for Pomodoro)
  Future<void> onTimerTick() async {
    await _soundManager.playSound(SoundEvent.timerTick);
  }

  /// Timer complete sound
  Future<void> onTimerComplete() async {
    await _soundManager.playSound(SoundEvent.timerComplete);
  }

  // ============================================================================
  // 📝 EXAM SOUNDS & NOTIFICATIONS
  // ============================================================================

  /// When quiz/exam starts
  Future<void> onExamStart({String? examName}) async {
    await _soundManager.playSound(SoundEvent.quizStarted);
    Logger.info(
        '📝 Sound: Exam started${examName != null ? ' - $examName' : ''}');
  }

  /// When quiz/exam completes
  Future<void> onExamComplete({
    required String userId,
    required String examName,
    required int score,
    required int totalQuestions,
    int? xpEarned,
  }) async {
    await _soundManager.playSound(SoundEvent.quizCompleted);
    final percentage = ((score / totalQuestions) * 100).toStringAsFixed(0);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Exam Complete! 📝',
      body:
          'You scored $score/$totalQuestions ($percentage%) on $examName${xpEarned != null ? ' (+$xpEarned XP)' : ''}',
      type: NotificationType.quizAvailable,
    );
  }

  /// When new exam is available
  Future<void> onExamAvailable({
    required String userId,
    required String examName,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'New Exam Available 📝',
      body: '$examName is now available to take',
      type: NotificationType.quizAvailable,
    );
  }

  /// Exam reminder
  Future<void> onExamReminder({
    required String userId,
    required String examName,
    required String timeUntil,
  }) async {
    await _soundManager.playSound(SoundEvent.alert);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Exam Reminder ⏰',
      body: '$examName starts in $timeUntil',
      type: NotificationType.eventReminder,
      priority: NotificationPriority.high,
    );
  }

  // ============================================================================
  // 🏆 GAMIFICATION & ACHIEVEMENT SOUNDS
  // ============================================================================

  /// When XP is earned
  Future<void> onXpEarned({
    required String userId,
    required int amount,
    String? reason,
  }) async {
    await _soundManager.playSound(SoundEvent.xpEarned);
    Logger.info(
        '✨ Sound: XP earned +$amount${reason != null ? ' ($reason)' : ''}');
  }

  /// When XP milestone is reached
  Future<void> onXpMilestone({
    required String userId,
    required int totalXp,
  }) async {
    await _soundManager.playSound(SoundEvent.achievementUnlocked);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'XP Milestone! ✨',
      body: 'You\'ve earned $totalXp total XP!',
      type: NotificationType.xpMilestone,
      priority: NotificationPriority.high,
    );
  }

  /// When achievement is unlocked
  Future<void> onAchievementUnlocked({
    required String userId,
    required String achievementName,
    String? description,
    int? xpReward,
  }) async {
    await _soundManager.playSound(SoundEvent.achievementUnlocked);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Achievement Unlocked! 🏆',
      body: '$achievementName${xpReward != null ? ' (+$xpReward XP)' : ''}',
      type: NotificationType.achievementUnlocked,
      priority: NotificationPriority.high,
    );
  }

  /// When user levels up
  Future<void> onLevelUp({
    required String userId,
    required int newLevel,
    List<String>? unlockedFeatures,
  }) async {
    await _soundManager.playSound(SoundEvent.levelUp);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Level Up! 🎉',
      body:
          'You\'ve reached Level $newLevel!${unlockedFeatures != null && unlockedFeatures.isNotEmpty ? ' New features unlocked!' : ''}',
      type: NotificationType.levelUp,
      priority: NotificationPriority.high,
    );
  }

  /// When streak is achieved/maintained
  Future<void> onStreakAchieved({
    required String userId,
    required int streakDays,
  }) async {
    await _soundManager.playSound(SoundEvent.streakMilestone);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Streak Milestone! 🔥',
      body: 'Amazing! $streakDays day streak!',
      type: NotificationType.streakAchieved,
      priority: NotificationPriority.high,
    );
  }

  /// When streak is at risk
  Future<void> onStreakAtRisk({
    required String userId,
    required int currentStreak,
  }) async {
    await _soundManager.playSound(SoundEvent.warning);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Streak at Risk! ⚠️',
      body: 'Study today to maintain your $currentStreak day streak!',
      type: NotificationType.streakAtRisk,
      priority: NotificationPriority.high,
    );
  }

  /// When streak is lost
  Future<void> onStreakLost({
    required String userId,
    required int previousStreak,
  }) async {
    await _soundManager.playSound(SoundEvent.error);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Streak Lost 😢',
      body: 'Your $previousStreak day streak has ended. Start a new one today!',
      type: NotificationType.streakLost,
    );
  }

  /// When badge is earned
  Future<void> onBadgeEarned({
    required String userId,
    required String badgeName,
  }) async {
    await _soundManager.playSound(SoundEvent.achievementUnlocked);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'New Badge! 🎖️',
      body: 'You\'ve earned the "$badgeName" badge!',
      type: NotificationType.badgeEarned,
      priority: NotificationPriority.high,
    );
  }

  /// When user ranks up
  Future<void> onRankUp({
    required String userId,
    required String newRank,
  }) async {
    await _soundManager.playSound(SoundEvent.leaderboardRankUp);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Rank Up! 📈',
      body: 'You\'ve achieved the rank of $newRank!',
      type: NotificationType.rankUp,
      priority: NotificationPriority.high,
    );
  }

  /// When daily reward is available
  Future<void> onDailyRewardAvailable({
    required String userId,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Daily Reward Ready! 🎁',
      body: 'Your daily reward is waiting for you!',
      type: NotificationType.dailyRewardAvailable,
    );
  }

  /// When daily reward is claimed
  Future<void> onDailyRewardClaimed({
    required String userId,
    required int reward,
    String? rewardType,
  }) async {
    await _soundManager.playSound(SoundEvent.success);
    Logger.info(
        '🎁 Sound: Daily reward claimed - $reward ${rewardType ?? 'XP'}');
  }

  /// When quest is assigned
  Future<void> onQuestAssigned({
    required String userId,
    required String questName,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'New Quest! 📜',
      body: 'You\'ve been assigned: $questName',
      type: NotificationType.questAssigned,
    );
  }

  /// When quest progresses
  Future<void> onQuestProgress({
    required String userId,
    required String questName,
    required int progress,
    required int total,
  }) async {
    await _soundManager.playSound(SoundEvent.success);
    Logger.info('📜 Sound: Quest progress - $questName ($progress/$total)');
  }

  /// When quest is completed
  Future<void> onQuestCompleted({
    required String userId,
    required String questName,
    int? reward,
  }) async {
    await _soundManager.playSound(SoundEvent.achievementUnlocked);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Quest Complete! ✅',
      body:
          'You\'ve completed: $questName${reward != null ? ' (+$reward XP)' : ''}',
      type: NotificationType.questCompleted,
      priority: NotificationPriority.high,
    );
  }

  // ============================================================================
  // ⚔️ BATTLE & TOURNAMENT SOUNDS
  // ============================================================================

  /// When battle invite is received
  Future<void> onBattleInvite({
    required String userId,
    required String challengerName,
  }) async {
    await _soundManager.playSound(SoundEvent.alert);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Battle Challenge! ⚔️',
      body: '$challengerName has challenged you to a battle!',
      type: NotificationType.battleInvite,
      priority: NotificationPriority.high,
    );
  }

  /// When battle starts
  Future<void> onBattleStart() async {
    await _soundService.playBattleStart();
    Logger.info('⚔️ Sound: Battle started');
  }

  /// When battle ends
  Future<void> onBattleEnd() async {
    await _soundService.playBattleEnd();
    Logger.info('⚔️ Sound: Battle ended');
  }

  /// When battle is won
  Future<void> onBattleWon({
    required String userId,
    required String opponentName,
    int? xpEarned,
  }) async {
    await _soundService.playBattleWin();
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Victory! 🏆',
      body:
          'You defeated $opponentName!${xpEarned != null ? ' (+$xpEarned XP)' : ''}',
      type: NotificationType.battleWon,
      priority: NotificationPriority.high,
    );
  }

  /// When battle is lost
  Future<void> onBattleLost({
    required String userId,
    required String opponentName,
  }) async {
    await _soundService.playBattleLose();
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Defeat 😢',
      body: 'You were defeated by $opponentName. Try again!',
      type: NotificationType.battleLost,
    );
  }

  /// When battle is tied
  Future<void> onBattleTied({
    required String userId,
    required String opponentName,
  }) async {
    await _soundService.playBattleTie();
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Draw! 🤝',
      body: 'Your battle with $opponentName ended in a tie!',
      type: NotificationType.battleTied,
    );
  }

  /// When tournament starts
  Future<void> onTournamentStart({
    required String userId,
    required String tournamentName,
  }) async {
    await _soundManager.playSound(SoundEvent.alert);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Tournament Starting! 🏟️',
      body: '$tournamentName is starting now!',
      type: NotificationType.tournamentStarting,
      priority: NotificationPriority.high,
    );
  }

  /// When tournament is won
  Future<void> onTournamentWon({
    required String userId,
    required String tournamentName,
    int? prize,
  }) async {
    await _soundManager.playSound(SoundEvent.levelUp);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Tournament Champion! 🏆',
      body:
          'You won $tournamentName!${prize != null ? ' Prize: $prize XP' : ''}',
      type: NotificationType.tournamentWon,
      priority: NotificationPriority.critical,
    );
  }

  // ============================================================================
  // 👥 SOCIAL SOUNDS & NOTIFICATIONS
  // ============================================================================

  /// When friend request is received
  Future<void> onFriendRequest({
    required String userId,
    required String fromUserName,
  }) async {
    await _soundManager.playSound(SoundEvent.notificationNormal);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Friend Request 👋',
      body: '$fromUserName wants to be your friend!',
      type: NotificationType.friendRequest,
    );
  }

  /// When friend request is accepted
  Future<void> onFriendRequestAccepted({
    required String userId,
    required String friendName,
  }) async {
    await _soundManager.playSound(SoundEvent.success);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'New Friend! 🎉',
      body: '$friendName accepted your friend request!',
      type: NotificationType.friendRequestAccepted,
    );
  }

  /// When user is followed
  Future<void> onNewFollower({
    required String userId,
    required String followerName,
  }) async {
    await _soundManager.playSound(SoundEvent.notificationNormal);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'New Follower 👀',
      body: '$followerName started following you!',
      type: NotificationType.friendRequest,
    );
  }

  /// When leaderboard rank changes
  Future<void> onLeaderboardUpdate({
    required String userId,
    required int newRank,
    required int previousRank,
  }) async {
    final improved = newRank < previousRank;
    if (improved) {
      await _soundManager.playSound(SoundEvent.leaderboardRankUp);
    }
    await NotificationService.sendNotification(
      userId: userId,
      title: improved ? 'Rank Up! 📈' : 'Leaderboard Update 📊',
      body: improved
          ? 'You moved up to #$newRank on the leaderboard!'
          : 'You\'re now #$newRank on the leaderboard',
      type: NotificationType.leaderboardUpdate,
    );
  }

  // ============================================================================
  // 👥 GROUP SOUNDS & NOTIFICATIONS
  // ============================================================================

  /// When group is created
  Future<void> onGroupCreated({required String groupName}) async {
    await _soundManager.playSound(SoundEvent.groupCreated);
    Logger.info('👥 Sound: Group created - $groupName');
  }

  /// When user joins a group
  Future<void> onGroupJoined({
    required String userId,
    required String groupName,
  }) async {
    await _soundManager.playSound(SoundEvent.groupJoined);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Joined Group 👥',
      body: 'You\'ve joined $groupName!',
      type: NotificationType.groupJoined,
    );
  }

  /// When member joins a group (for group members)
  Future<void> onMemberJoined({
    required String groupId,
    required String memberName,
  }) async {
    await _soundManager.playSound(SoundEvent.memberJoined);
    Logger.info('👥 Sound: Member joined - $memberName');
  }

  /// When member leaves a group
  Future<void> onMemberLeft({
    required String groupId,
    required String memberName,
  }) async {
    await _soundManager.playSound(SoundEvent.memberLeft);
    Logger.info('👥 Sound: Member left - $memberName');
  }

  /// When group invite is received
  Future<void> onGroupInvite({
    required String userId,
    required String groupName,
    required String inviterName,
  }) async {
    await _soundManager.playSound(SoundEvent.notificationNormal);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Group Invite 📬',
      body: '$inviterName invited you to join $groupName',
      type: NotificationType.groupInvite,
    );
  }

  /// When role is changed
  Future<void> onRoleChanged({
    required String userId,
    required String groupName,
    required String newRole,
  }) async {
    await _soundManager.playSound(SoundEvent.roleChanged);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Role Updated 👑',
      body: 'You\'re now a $newRole in $groupName',
      type: NotificationType.groupRoleChanged,
    );
  }

  // ============================================================================
  // 💬 MESSAGE SOUNDS
  // ============================================================================

  /// When message is sent
  Future<void> onMessageSent() async {
    await _soundManager.playSound(SoundEvent.messageSent);
  }

  /// When message is received
  Future<void> onMessageReceived({
    required String userId,
    required String senderName,
    String? preview,
    bool isGroupMessage = false,
  }) async {
    await _soundManager.playSound(SoundEvent.messageReceived);
    await NotificationService.sendNotification(
      userId: userId,
      title: isGroupMessage ? 'Group Message 👥' : 'New Message 💬',
      body: '$senderName: ${preview ?? 'Sent you a message'}',
      type: isGroupMessage
          ? NotificationType.groupMessage
          : NotificationType.directMessage,
    );
  }

  /// When user is mentioned
  Future<void> onMention({
    required String userId,
    required String mentionerName,
    required String context,
  }) async {
    await _soundManager.playSound(SoundEvent.mention);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'You were mentioned! 📢',
      body: '$mentionerName mentioned you: $context',
      type: NotificationType.groupMention,
      priority: NotificationPriority.high,
    );
  }

  /// When reaction is added
  Future<void> onReaction() async {
    await _soundManager.playSound(SoundEvent.reaction);
  }

  /// When reply is received
  Future<void> onReplyReceived({
    required String userId,
    required String replierName,
  }) async {
    await _soundManager.playSound(SoundEvent.replyReceived);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'New Reply 💬',
      body: '$replierName replied to your message',
      type: NotificationType.directMessage,
    );
  }

  /// When message is pinned
  Future<void> onMessagePinned() async {
    await _soundManager.playSound(SoundEvent.pinned);
  }

  /// When message is edited
  Future<void> onMessageEdited() async {
    await _soundManager.playSound(SoundEvent.messageEdited);
  }

  /// When message is deleted
  Future<void> onMessageDeleted() async {
    await _soundManager.playSound(SoundEvent.messageDeleted);
  }

  // ============================================================================
  // ✅ VERIFICATION & ACCOUNT SOUNDS
  // ============================================================================

  /// When user gets verified
  Future<void> onVerificationApproved({
    required String userId,
  }) async {
    await _soundManager.playSound(SoundEvent.achievementUnlocked);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Verified! ✅',
      body: 'Congratulations! Your creator verification has been approved!',
      type: NotificationType.general,
      priority: NotificationPriority.high,
    );
  }

  /// When verification is rejected
  Future<void> onVerificationRejected({
    required String userId,
    String? reason,
  }) async {
    await _soundManager.playSound(SoundEvent.error);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Verification Update',
      body:
          'Your verification request was not approved.${reason != null ? ' Reason: $reason' : ''}',
      type: NotificationType.general,
    );
  }

  /// When verification is pending
  Future<void> onVerificationSubmitted({
    required String userId,
  }) async {
    await _soundManager.playSound(SoundEvent.success);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Verification Submitted 📋',
      body: 'Your verification request has been submitted for review.',
      type: NotificationType.general,
    );
  }

  // ============================================================================
  // 🤖 AI SOUNDS & NOTIFICATIONS
  // ============================================================================

  /// When AI generation starts
  Future<void> onAiGenerationStarted({
    required String userId,
    String? type,
  }) async {
    await _soundManager.playSound(SoundEvent.buttonPress);
    Logger.info(
        '🤖 Sound: AI generation started${type != null ? ' - $type' : ''}');
  }

  /// When AI generation completes
  Future<void> onAiGenerationComplete({
    required String userId,
    required String type,
  }) async {
    await _soundManager.playSound(SoundEvent.success);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'AI Generation Complete 🤖',
      body: 'Your $type is ready!',
      type: NotificationType.aiImageGenerated,
    );
  }

  /// When AI generation fails
  Future<void> onAiGenerationError({
    required String userId,
    String? errorMessage,
  }) async {
    await _soundManager.playSound(SoundEvent.error);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'AI Generation Failed',
      body: errorMessage ?? 'Something went wrong. Please try again.',
      type: NotificationType.aiGenerationError,
    );
  }

  /// When AI tutor is ready
  Future<void> onAiTutorReady({
    required String userId,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'AI Tutor Ready 🤖',
      body: 'Your AI tutor is ready to help you study!',
      type: NotificationType.aiTutorReady,
    );
  }

  /// When AI has a suggestion
  Future<void> onAiSuggestion({
    required String userId,
    required String suggestion,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'AI Suggestion 💡',
      body: suggestion,
      type: NotificationType.aiSuggestion,
    );
  }

  // ============================================================================
  // 📄 CONTENT & DOCUMENT SOUNDS
  // ============================================================================

  /// When document is shared
  Future<void> onDocumentShared({
    required String userId,
    required String sharerName,
    required String documentName,
  }) async {
    await _soundManager.playSound(SoundEvent.notificationNormal);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Document Shared 📄',
      body: '$sharerName shared "$documentName" with you',
      type: NotificationType.documentShared,
    );
  }

  /// When poll is created
  Future<void> onPollCreated({
    required String userId,
    required String pollQuestion,
    required String creatorName,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'New Poll 📊',
      body: '$creatorName created a poll: "$pollQuestion"',
      type: NotificationType.pollCreated,
    );
  }

  /// When event is created
  Future<void> onEventCreated({
    required String userId,
    required String eventName,
    required String creatorName,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'New Event 📅',
      body: '$creatorName created: "$eventName"',
      type: NotificationType.eventCreated,
    );
  }

  /// Event reminder
  Future<void> onEventReminder({
    required String userId,
    required String eventName,
    required String timeUntil,
  }) async {
    await _soundManager.playSound(SoundEvent.alert);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Event Reminder ⏰',
      body: '$eventName starts in $timeUntil',
      type: NotificationType.eventReminder,
      priority: NotificationPriority.high,
    );
  }

  // ============================================================================
  // 🔔 SYSTEM SOUNDS & NOTIFICATIONS
  // ============================================================================

  /// When there's a system update
  Future<void> onSystemUpdate({
    required String userId,
    required String updateTitle,
    required String updateMessage,
  }) async {
    await _soundManager.playSound(SoundEvent.alert);
    await NotificationService.sendNotification(
      userId: userId,
      title: updateTitle,
      body: updateMessage,
      type: NotificationType.systemUpdate,
      priority: NotificationPriority.high,
    );
  }

  /// When maintenance is scheduled
  Future<void> onMaintenanceScheduled({
    required String userId,
    required String maintenanceTime,
  }) async {
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Scheduled Maintenance 🔧',
      body: 'FLAIRE will be undergoing maintenance at $maintenanceTime',
      type: NotificationType.maintenanceScheduled,
    );
  }

  /// Security alert
  Future<void> onSecurityAlert({
    required String userId,
    required String alertMessage,
  }) async {
    await _soundManager.playSound(SoundEvent.alert);
    await NotificationService.sendNotification(
      userId: userId,
      title: 'Security Alert 🔐',
      body: alertMessage,
      type: NotificationType.securityAlert,
      priority: NotificationPriority.critical,
    );
  }

  // ============================================================================
  // 🖱️ UI SOUNDS
  // ============================================================================

  /// Button press sound
  Future<void> onButtonPress() async {
    await _soundManager.playSound(SoundEvent.buttonPress);
  }

  /// Toggle sound
  Future<void> onToggle() async {
    await _soundManager.playSound(SoundEvent.toggle);
  }

  /// Swipe sound
  Future<void> onSwipe() async {
    await _soundManager.playSound(SoundEvent.swipe);
  }

  /// Success sound (generic)
  Future<void> onSuccess() async {
    await _soundManager.playSound(SoundEvent.success);
  }

  /// Error sound (generic)
  Future<void> onError() async {
    await _soundManager.playSound(SoundEvent.error);
  }

  /// Warning sound (generic)
  Future<void> onWarning() async {
    await _soundManager.playSound(SoundEvent.warning);
  }

  /// Page transition sound
  Future<void> onPageTransition() async {
    await _soundManager.playSound(SoundEvent.pageTransition);
  }

  // ============================================================================
  // 🎵 AMBIENT SOUNDS (Study Mode)
  // ============================================================================

  /// Start ambient rain sound
  Future<void> startAmbientRain() async {
    await _soundManager.playAmbient(SoundEvent.ambientRain);
  }

  /// Start ambient ocean sound
  Future<void> startAmbientOcean() async {
    await _soundManager.playAmbient(SoundEvent.ambientOcean);
  }

  /// Start ambient forest sound
  Future<void> startAmbientForest() async {
    await _soundManager.playAmbient(SoundEvent.ambientForest);
  }

  /// Start white noise
  Future<void> startWhiteNoise() async {
    await _soundManager.playAmbient(SoundEvent.ambientWhiteNoise);
  }

  /// Start brown noise
  Future<void> startBrownNoise() async {
    await _soundManager.playAmbient(SoundEvent.ambientBrownNoise);
  }

  /// Start lo-fi music
  Future<void> startLofi() async {
    await _soundManager.playAmbient(SoundEvent.ambientLofi);
  }

  /// Stop ambient sound
  Future<void> stopAmbient() async {
    await _soundManager.stopAmbient();
  }
}
