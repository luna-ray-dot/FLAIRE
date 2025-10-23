# ✅ Notification System - Integration Checklist

Use this checklist to complete the notification system integration in FLAIRE.

---

## 🎯 Quick Start (Do These First)

### Step 1: Add Sound Files ⏱️ 5 minutes

**Option A: Generate Placeholder Sounds**
```bash
cd /home/kali/Desktop/FLAIRE
./generate_sounds.sh
```

**Option B: Download Professional Sounds**
1. Visit https://www.zapsplat.com/ or https://freesound.org/
2. Download 6 notification sounds (.mp3 format)
3. Name them:
   - `message_received.mp3`
   - `mention.mp3`
   - `achievement.mp3`
   - `levelup.mp3`
   - `alert.mp3`
   - `notification.mp3`
4. Copy to: `android/app/src/main/res/raw/`

**For iOS (after adding Android sounds):**
```bash
# Convert .mp3 to .aiff
ffmpeg -i android/app/src/main/res/raw/message_received.mp3 -acodec pcm_s16le ios/Runner/message_received.aiff
ffmpeg -i android/app/src/main/res/raw/mention.mp3 -acodec pcm_s16le ios/Runner/mention.aiff
ffmpeg -i android/app/src/main/res/raw/achievement.mp3 -acodec pcm_s16le ios/Runner/achievement.aiff
ffmpeg -i android/app/src/main/res/raw/levelup.mp3 -acodec pcm_s16le ios/Runner/levelup.aiff
ffmpeg -i android/app/src/main/res/raw/alert.mp3 -acodec pcm_s16le ios/Runner/alert.aiff
ffmpeg -i android/app/src/main/res/raw/notification.mp3 -acodec pcm_s16le ios/Runner/notification.aiff
```

Then add to Xcode:
1. Open `ios/Runner.xcworkspace` in Xcode
2. Right-click on "Runner" → "Add Files to 'Runner'"
3. Select all 6 `.aiff` files
4. Check "Copy items if needed"
5. Click "Add"

**Checklist:**
- [ ] Sound files added to Android (`android/app/src/main/res/raw/`)
- [ ] Sound files converted to .aiff for iOS
- [ ] .aiff files added to Xcode project
- [ ] Sounds tested on real device

---

### Step 2: Initialize Background Scheduler ⏱️ 2 minutes

**Edit `lib/main.dart`:**

Find the `main()` function and add:

```dart
import 'services/background_notification_scheduler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Firebase initialization (already exists)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Notification service (already exists)
  await NotificationService.initialize();
  
  // ⬇️ ADD THESE TWO LINES ⬇️
  await BackgroundNotificationScheduler.initialize();
  await BackgroundNotificationScheduler.registerPeriodicTasks();
  // ⬆️ ADD THESE TWO LINES ⬆️
  
  runApp(const MyApp());
}
```

**Checklist:**
- [ ] Import added to main.dart
- [ ] `initialize()` called in main()
- [ ] `registerPeriodicTasks()` called in main()
- [ ] App builds without errors

---

### Step 3: Test Notifications ⏱️ 10 minutes

**Add test buttons to a debug/settings screen:**

```dart
import '../utils/notification_testing_helper.dart';

// In your build method:
Column(
  children: [
    ElevatedButton(
      onPressed: () async {
        await NotificationTestingHelper.runAllTests();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Test complete! Check your notifications')),
        );
      },
      child: Text('Test All Notifications'),
    ),
    SizedBox(height: 8),
    ElevatedButton(
      onPressed: () async {
        await NotificationTestingHelper.testSounds();
      },
      child: Text('Test Sounds'),
    ),
    SizedBox(height: 8),
    ElevatedButton(
      onPressed: () async {
        await NotificationTestingHelper.testDeepLinking();
      },
      child: Text('Test Deep Linking'),
    ),
  ],
)
```

**Run on physical device and test:**
- [ ] "Test All Notifications" button sends all 31 notification types
- [ ] All notifications appear on device
- [ ] Sounds play correctly
- [ ] Tapping notifications navigates to correct screens
- [ ] Badge count updates

---

## 🔌 Service Integration (Do These Next)

### StudyService ⏱️ 10 minutes

**Edit `lib/services/study_service.dart`:**

**1. Add import at top:**
```dart
import 'service_notifications.dart';
```

**2. In `startStudySession()` method:**
```dart
Future<void> startStudySession({
  required String userId,
  required String subject,
  // ... other params
}) async {
  // ... existing code ...
  
  // ⬇️ ADD THIS ⬇️
  // Schedule reminder 15 minutes before session
  final reminderTime = startTime.subtract(Duration(minutes: 15));
  if (reminderTime.isAfter(DateTime.now())) {
    await StudyServiceNotifications.scheduleSessionReminder(
      userId: userId,
      sessionId: sessionId,
      subject: subject,
      startTime: startTime,
    );
  }
  // ⬆️ ADD THIS ⬆️
}
```

**3. In `completeStudySession()` method:**
```dart
Future<void> completeStudySession({
  required String userId,
  required String sessionId,
  required Duration duration,
}) async {
  // ... existing code ...
  
  // ⬇️ ADD THIS ⬇️
  // Notify session complete
  await NotificationIntegration.studySessionComplete(
    userId: userId,
    sessionId: sessionId,
    duration: duration,
  );
  // ⬆️ ADD THIS ⬆️
}
```

**4. Create daily streak check method:**
```dart
Future<void> checkAndNotifyStreak(String userId) async {
  final userData = await _getUserData(userId);
  final currentStreak = userData['currentStreak'] as int? ?? 0;
  
  if (currentStreak > 0) {
    final today = DateTime.now();
    final lastStudyDate = (userData['lastStudyDate'] as Timestamp?)?.toDate();
    
    if (lastStudyDate == null || !isSameDay(lastStudyDate, today)) {
      await StudyServiceNotifications.sendStreakReminder(
        userId: userId,
        currentStreak: currentStreak,
      );
    }
  }
}

bool isSameDay(DateTime date1, DateTime date2) {
  return date1.year == date2.year &&
         date1.month == date2.month &&
         date1.day == date2.day;
}
```

**Checklist:**
- [ ] Import added to StudyService
- [ ] Session reminder notification added to `startStudySession()`
- [ ] Complete notification added to `completeStudySession()`
- [ ] Streak reminder method created
- [ ] Tested on device

---

### AchievementService ⏱️ 5 minutes

**Edit `lib/services/achievement_service.dart`:**

**1. Add import:**
```dart
import 'service_notifications.dart';
```

**2. In achievement unlock method:**
```dart
Future<void> unlockAchievement({
  required String userId,
  required String achievementId,
}) async {
  // ... existing code to unlock achievement ...
  
  // ⬇️ ADD THIS ⬇️
  final achievement = await _getAchievement(achievementId);
  await AchievementServiceNotifications.notifyUnlock(
    userId: userId,
    achievementId: achievementId,
    achievementName: achievement.name,
    description: achievement.description,
  );
  // ⬆️ ADD THIS ⬆️
}
```

**3. In level up method:**
```dart
Future<void> handleLevelUp({
  required String userId,
  required int newLevel,
  required int xpEarned,
}) async {
  // ... existing code ...
  
  // ⬇️ ADD THIS ⬇️
  await AchievementServiceNotifications.notifyLevelUp(
    userId: userId,
    newLevel: newLevel,
    xpEarned: xpEarned,
  );
  // ⬆️ ADD THIS ⬆️
}
```

**Checklist:**
- [ ] Import added to AchievementService
- [ ] Notification added to achievement unlock
- [ ] Notification added to level up
- [ ] Tested on device

---

### FlashcardsService ⏱️ 5 minutes

**Edit `lib/services/flashcards_service.dart`:**

**1. Add import:**
```dart
import 'service_notifications.dart';
```

**2. Create/update daily check method:**
```dart
Future<void> checkDueFlashcardsAndNotify(String userId) async {
  final now = DateTime.now();
  
  final dueCards = await FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('flashcards')
      .where('nextReviewDate', isLessThanOrEqualTo: now)
      .where('isArchived', isEqualTo: false)
      .get();
  
  if (dueCards.docs.isNotEmpty) {
    // Get subject of first card
    final firstCard = dueCards.docs.first.data();
    final subjectId = firstCard['subjectId'] as String? ?? 'general';
    
    await FlashcardServiceNotifications.notifyDueCards(
      userId: userId,
      count: dueCards.docs.length,
      subjectId: subjectId,
    );
  }
}
```

**Checklist:**
- [ ] Import added to FlashcardsService
- [ ] Daily check method created
- [ ] Method called from appropriate place
- [ ] Tested on device

---

### SocialService ⏱️ 10 minutes

**Edit `lib/services/social_service.dart`:**

**1. Add import:**
```dart
import 'service_notifications.dart';
```

**2. In friend request method:**
```dart
Future<void> sendFriendRequest({
  required String fromUserId,
  required String toUserId,
}) async {
  // ... existing code ...
  
  // ⬇️ ADD THIS ⬇️
  final fromUser = await _getUser(fromUserId);
  await SocialServiceNotifications.notifyFriendRequest(
    userId: toUserId,
    requesterId: fromUserId,
    requesterName: fromUser.displayName,
  );
  // ⬆️ ADD THIS ⬆️
}
```

**3. In message send method:**
```dart
Future<void> sendDirectMessage({
  required String fromUserId,
  required String toUserId,
  required String message,
}) async {
  // ... existing code ...
  
  // ⬇️ ADD THIS ⬇️
  final fromUser = await _getUser(fromUserId);
  await SocialServiceNotifications.notifyMessage(
    userId: toUserId,
    senderId: fromUserId,
    senderName: fromUser.displayName,
    message: message,
    conversationId: conversationId,
  );
  // ⬆️ ADD THIS ⬆️
}
```

**Checklist:**
- [ ] Import added to SocialService
- [ ] Friend request notification added
- [ ] Direct message notification added
- [ ] Tested on device

---

### ExamService ⏱️ 5 minutes

**Edit `lib/services/exam_service.dart`:**

**1. Add import:**
```dart
import 'service_notifications.dart';
```

**2. When quiz becomes available:**
```dart
Future<void> publishQuiz({
  required String quizId,
  required String title,
  required List<String> targetUserIds,
}) async {
  // ... existing code ...
  
  // ⬇️ ADD THIS ⬇️
  for (final userId in targetUserIds) {
    await ExamServiceNotifications.notifyQuizAvailable(
      userId: userId,
      quizId: quizId,
      quizTitle: title,
    );
  }
  // ⬆️ ADD THIS ⬆️
}
```

**Checklist:**
- [ ] Import added to ExamService
- [ ] Quiz available notification added
- [ ] Tested on device

---

### AIService ⏱️ 10 minutes

**Edit `lib/services/ai_service.dart`:**

**1. Add import:**
```dart
import 'service_notifications.dart';
```

**2. When AI tutor analysis complete:**
```dart
Future<void> completeTutorAnalysis({
  required String userId,
  required String tutorId,
}) async {
  // ... existing code ...
  
  // ⬇️ ADD THIS ⬇️
  await AIServiceNotifications.notifyTutorReady(
    userId: userId,
    tutorId: tutorId,
  );
  // ⬆️ ADD THIS ⬆️
}
```

**3. When AI generates insight:**
```dart
Future<void> saveInsight({
  required String userId,
  required String insightId,
  required String insightText,
}) async {
  // ... existing code ...
  
  // ⬇️ ADD THIS ⬇️
  await AIServiceNotifications.notifyInsight(
    userId: userId,
    insightId: insightId,
    insightText: insightText,
  );
  // ⬆️ ADD THIS ⬆️
}
```

**4. When image generation starts:**
```dart
Future<String> generateImage({
  required String userId,
  required String prompt,
}) async {
  final generationId = Uuid().v4();
  
  // ⬇️ ADD THIS ⬇️
  await AIServiceNotifications.notifyGenerationStarted(
    userId: userId,
    generationId: generationId,
    contentType: 'image',
  );
  // ⬆️ ADD THIS ⬆️
  
  // ... existing generation code ...
  
  // When complete:
  await AIServiceNotifications.notifyImageGenerated(
    userId: userId,
    imageId: imageId,
    prompt: prompt,
  );
  
  return imageId;
}
```

**5. When video generation starts:**
```dart
Future<String> generateVideo({
  required String userId,
  required String topic,
}) async {
  final generationId = Uuid().v4();
  
  // ⬇️ ADD THIS ⬇️
  await AIServiceNotifications.notifyGenerationStarted(
    userId: userId,
    generationId: generationId,
    contentType: 'video',
  );
  // ⬆️ ADD THIS ⬆️
  
  // ... existing generation code ...
  
  // When complete:
  await AIServiceNotifications.notifyVideoGenerated(
    userId: userId,
    videoId: videoId,
    topic: topic,
  );
  
  return videoId;
}
```

**Checklist:**
- [ ] Import added to AIService
- [ ] Tutor ready notification added
- [ ] Insight notification added
- [ ] Image generation notifications added (start + complete)
- [ ] Video generation notifications added (start + complete)
- [ ] Error notifications added (if generation fails)
- [ ] Tested on device

---

## 📱 Manual Testing on Device

### Test Foreground State ⏱️ 5 minutes
- [ ] Open app
- [ ] Trigger a notification (use test buttons or real action)
- [ ] Notification appears as banner at top
- [ ] Sound plays
- [ ] Tap notification → navigates to correct screen

### Test Background State ⏱️ 5 minutes
- [ ] Open app
- [ ] Press home button (app in background)
- [ ] Trigger a notification
- [ ] Notification appears in system tray
- [ ] Sound plays
- [ ] Tap notification → opens app and navigates to correct screen

### Test Terminated State ⏱️ 5 minutes
- [ ] Force quit app (swipe up from app switcher)
- [ ] Trigger a notification
- [ ] Notification appears in system tray
- [ ] Sound plays
- [ ] Tap notification → launches app and navigates to correct screen

### Test Sound Files ⏱️ 5 minutes
- [ ] Message notification plays `message_received` sound
- [ ] @Mention notification plays `mention` sound
- [ ] Achievement notification plays `achievement` sound
- [ ] Level up notification plays `levelup` sound
- [ ] Security alert plays `alert` sound
- [ ] Other notifications play `notification` sound

### Test Background Jobs ⏱️ Variable
- [ ] Wait until 9:00 AM → Flashcard due notification appears (if due)
- [ ] Wait until 8:00 PM → Streak reminder appears (if not studied)
- [ ] Create event for tomorrow → 24h reminder appears
- [ ] Create event for 2 hours from now → 1h reminder appears
- [ ] Check next day at 10:00 PM → Leaderboard update (if moved up 5+)

### Test Deep Linking ⏱️ 10 minutes
Test tapping each notification type navigates correctly:
- [ ] Message → Opens conversation
- [ ] Group message → Opens group
- [ ] @Mention → Opens conversation/group with message highlighted
- [ ] Friend request → Opens friends screen
- [ ] Achievement → Opens achievements screen
- [ ] Level up → Opens profile/achievements
- [ ] Flashcard due → Opens flashcard review for subject
- [ ] Quiz available → Opens quiz
- [ ] AI image → Opens AI gallery with image
- [ ] AI video → Opens video player
- [ ] Event reminder → Opens event details
- [ ] All other types navigate correctly

### Test Firebase Cloud Messaging ⏱️ 10 minutes
- [ ] Go to Firebase Console → Cloud Messaging
- [ ] Send test notification with custom data
- [ ] Verify received in all 3 states (foreground, background, terminated)
- [ ] Verify data is parsed correctly
- [ ] Verify deep linking works from FCM notification

---

## 🐛 Troubleshooting

### Notifications Not Appearing

**Check permissions:**
```dart
import 'package:firebase_messaging/firebase_messaging.dart';

void checkPermissions() async {
  final settings = await FirebaseMessaging.instance.requestPermission();
  print('Permission status: ${settings.authorizationStatus}');
  
  if (settings.authorizationStatus == AuthorizationStatus.denied) {
    print('User denied notification permissions');
  }
}
```

**Check FCM token:**
```dart
void checkFCMToken() async {
  final token = await FirebaseMessaging.instance.getToken();
  print('FCM Token: $token');
  
  if (token == null) {
    print('FCM token is null - check Firebase configuration');
  }
}
```

**Check NotificationService initialization:**
- [ ] `NotificationService.initialize()` called in main.dart
- [ ] Called before `runApp()`
- [ ] No errors in console during initialization

### Sounds Not Playing

**Android:**
- [ ] Sound files exist in `android/app/src/main/res/raw/`
- [ ] Files are .mp3 format
- [ ] Files are lowercase with underscores (no spaces, no dashes)
- [ ] Device is not in silent mode
- [ ] Notification channel has sound enabled

**iOS:**
- [ ] Sound files added to Xcode project
- [ ] Files are .aiff format
- [ ] Files copied to bundle (not just referenced)
- [ ] Device is not in silent mode
- [ ] "Sounds" toggle is ON in notification settings

### Background Jobs Not Running

**Android:**
- [ ] WorkManager dependency in pubspec.yaml
- [ ] Battery optimization disabled for app
- [ ] App not in "Doze" mode
- [ ] Check logs: `adb logcat | grep WorkManager`

**iOS:**
- [ ] Background Modes enabled in Xcode
- [ ] Background Fetch enabled
- [ ] App not terminated by system
- [ ] Check logs in Xcode console

### Deep Linking Not Working

- [ ] Route defined in GoRouter configuration
- [ ] Data passed correctly in notification
- [ ] Test navigation manually: `context.go('/path')`
- [ ] Check console for navigation errors

---

## ✅ Final Checklist

### Infrastructure ✅ Already Complete
- [x] NotificationService (586 lines)
- [x] FCM integration
- [x] Local notifications
- [x] Deep linking
- [x] Priority handling
- [x] Quiet hours
- [x] Batching
- [x] Context-awareness

### Sound Files ⏳ In Progress
- [ ] 6 sound files added to Android
- [ ] 6 sound files converted to .aiff
- [ ] 6 sound files added to Xcode
- [ ] Sounds tested on real device

### Background Jobs ⏳ Need Initialization
- [ ] BackgroundNotificationScheduler imported in main.dart
- [ ] `.initialize()` called
- [ ] `.registerPeriodicTasks()` called
- [ ] Tested background execution

### Service Integration ⏳ Need Implementation
- [ ] StudyService wired
- [ ] AchievementService wired
- [ ] FlashcardsService wired
- [ ] SocialService wired
- [ ] ExamService wired
- [ ] AIService wired

### Testing ⏳ Need Device Testing
- [ ] All 31 notification types tested
- [ ] Foreground state tested
- [ ] Background state tested
- [ ] Terminated state tested
- [ ] Sounds tested
- [ ] Deep linking tested
- [ ] Background jobs tested
- [ ] FCM tested

---

## 🎉 When Everything is Done

You'll have a production-ready notification system with:

✅ 31 notification types fully wired  
✅ Device-level notifications (not just in-app)  
✅ Custom sounds for each type  
✅ Deep linking to all screens  
✅ Background jobs for daily checks  
✅ Smart features (batching, quiet hours, context-awareness)  
✅ Comprehensive testing  
✅ Complete documentation  

**Estimated Total Time:** 2-3 hours

---

## 📚 Reference Documentation

- **Complete Summary:** `NOTIFICATION_COMPLETE_SUMMARY.md`
- **Visual Diagram:** `NOTIFICATION_VISUAL_DIAGRAM.txt`
- **System Audit:** `NOTIFICATION_SYSTEM_AUDIT.md`
- **Implementation Guide:** `NOTIFICATION_IMPLEMENTATION_GUIDE.md`

---

**Questions? Check the documentation or examine the helper classes:**
- `lib/utils/notification_integration.dart` - 30+ helper methods
- `lib/services/service_notifications.dart` - Service-specific helpers
- `lib/services/background_notification_scheduler.dart` - Background jobs
- `lib/utils/notification_testing_helper.dart` - Testing utilities
