# 🎯 FLAIRE App - What's Next? (Critical Tasks)

**Date:** October 21, 2025  
**Status:** Notification Infrastructure Complete, Integration Pending

---

## ⚠️ CRITICAL - Must Complete Now

### 1. 🔴 **Initialize Background Notification Scheduler** ⏱️ 2 minutes

**Why:** Background jobs won't run without initialization.

**Action Required:**

Edit `lib/main.dart` and add these lines:

```dart
// Add import at top
import 'services/background_notification_scheduler.dart';

// In main() function, add AFTER line 75 (after advanced notification init):
await advanced_notifications.NotificationService.initialize();

// ⬇️ ADD THESE TWO LINES ⬇️
await BackgroundNotificationScheduler.initialize();
await BackgroundNotificationScheduler.registerPeriodicTasks();
// ⬆️ ADD THESE TWO LINES ⬆️

runApp(const FlaireApp());
```

**Result:** Daily flashcard checks, streak reminders, event reminders, and leaderboard updates will run automatically.

---

### 2. 🔴 **Add Sound Files** ⏱️ 5-10 minutes

**Why:** Notifications won't have sound without audio files.

**Current Status:** ❌ No sound files exist (only README in raw/ folder)

**Option A: Generate Placeholder Sounds (Quick)**
```bash
cd /home/kali/Desktop/FLAIRE
./generate_sounds.sh
```

**Option B: Download Professional Sounds (Recommended)**
1. Visit https://www.zapsplat.com/ or https://freesound.org/
2. Search for:
   - "notification" (for general notification.mp3)
   - "message pop" (for message_received.mp3)
   - "mention ping" (for mention.mp3)
   - "achievement unlock" (for achievement.mp3)
   - "level up" (for levelup.mp3)
   - "alert beep" (for alert.mp3)
3. Download 6 sounds as .mp3 files
4. Rename them exactly:
   - `message_received.mp3`
   - `mention.mp3`
   - `achievement.mp3`
   - `levelup.mp3`
   - `alert.mp3`
   - `notification.mp3`
5. Copy to: `android/app/src/main/res/raw/`

**For iOS (after Android sounds added):**
```bash
# Convert to .aiff format
cd android/app/src/main/res/raw
for file in *.mp3; do
  ffmpeg -i "$file" -acodec pcm_s16le "../../../../ios/Runner/${file%.mp3}.aiff"
done
```

Then open Xcode and add .aiff files to project:
1. `open ios/Runner.xcworkspace`
2. Right-click "Runner" → "Add Files to 'Runner'"
3. Select all 6 `.aiff` files from `ios/Runner/`
4. Check "Copy items if needed"
5. Click "Add"

**Result:** All notifications will play appropriate sounds.

---

### 3. 🟡 **Wire Services with Notifications** ⏱️ 2-3 hours

**Why:** Services won't send notifications until you add the calls.

**Current Status:** ❌ Helper classes created, but not used in actual services

**Priority Order:**

#### A. StudyService (15 minutes)
```dart
// lib/services/study_service.dart

import 'service_notifications.dart';

// In startStudySession() method:
await StudyServiceNotifications.scheduleSessionReminder(
  userId: userId,
  subject: subject,
  sessionId: sessionId,
  sessionTime: startTime,
);

// Add method for streak check:
Future<void> checkDailyStreak(String userId) async {
  // Get user's streak data
  final userData = await _getUserData(userId);
  final currentStreak = userData['currentStreak'] as int? ?? 0;
  
  if (currentStreak > 0 && !_studiedToday(userId)) {
    await StudyServiceNotifications.sendStreakReminder(
      userId: userId,
      currentStreak: currentStreak,
    );
  }
}
```

#### B. AchievementService (10 minutes)
```dart
// lib/services/achievement_service.dart

import 'service_notifications.dart';

// In unlockAchievement() method:
await AchievementServiceNotifications.notifyUnlock(
  userId: userId,
  achievementId: achievementId,
  achievementName: achievement.name,
  description: achievement.description,
);

// In levelUp() method:
await AchievementServiceNotifications.notifyLevelUp(
  userId: userId,
  newLevel: newLevel,
  xpEarned: xpEarned,
);
```

#### C. SocialService (20 minutes)
```dart
// lib/services/social_service.dart

import 'service_notifications.dart';

// In sendFriendRequest():
await SocialServiceNotifications.notifyFriendRequest(
  userId: toUserId,
  requesterId: fromUserId,
  requesterName: fromUser.displayName,
);

// In sendDirectMessage():
await SocialServiceNotifications.notifyMessage(
  userId: toUserId,
  senderId: fromUserId,
  senderName: fromUser.displayName,
  message: messageText,
  conversationId: conversationId,
);
```

#### D. FlashcardsService (10 minutes)
Already handled by background job, but add immediate check:
```dart
// lib/services/flashcards_service.dart

import 'service_notifications.dart';

Future<void> checkDueFlashcards(String userId) async {
  final dueCount = await _getDueFlashcardsCount(userId);
  if (dueCount > 0) {
    await FlashcardServiceNotifications.notifyDueCards(
      userId: userId,
      count: dueCount,
      subjectId: await _getFirstDueSubject(userId),
    );
  }
}
```

#### E. ExamService (10 minutes)
```dart
// lib/services/exam_service.dart

import 'service_notifications.dart';

// When quiz is published:
await ExamServiceNotifications.notifyQuizAvailable(
  userId: userId,
  quizId: quizId,
  quizTitle: quiz.title,
);
```

#### F. AIService (20 minutes)
```dart
// lib/services/ai_service.dart

import 'service_notifications.dart';

// When starting generation:
await AIServiceNotifications.notifyGenerationStarted(
  userId: userId,
  generationId: generationId,
  contentType: 'image', // or 'video'
);

// When image ready:
await AIServiceNotifications.notifyImageGenerated(
  userId: userId,
  imageId: imageId,
  prompt: prompt,
);

// When video ready:
await AIServiceNotifications.notifyVideoGenerated(
  userId: userId,
  videoId: videoId,
  topic: topic,
);

// When tutor analysis complete:
await AIServiceNotifications.notifyTutorReady(
  userId: userId,
  tutorId: tutorId,
);
```

**Reference:** Follow `NOTIFICATION_INTEGRATION_CHECKLIST.md` for detailed code examples.

---

## 🟢 RECOMMENDED - Should Complete Soon

### 4. **Test Notifications on Real Device** ⏱️ 30 minutes

**Why:** Ensure everything works before users see it.

**Action Required:**

1. Add test UI to a debug/settings screen:

```dart
// In lib/screens/debug_screen.dart or settings
import '../utils/notification_testing_helper.dart';

ElevatedButton(
  onPressed: () async {
    await NotificationTestingHelper.runAllTests();
  },
  child: Text('Test All Notifications'),
),
```

2. Build and run on physical device:
```bash
flutter run --release
```

3. Test checklist:
   - [ ] Tap "Test All Notifications"
   - [ ] Verify 31 notifications appear
   - [ ] Verify sounds play
   - [ ] Tap each notification → navigates correctly
   - [ ] Test in foreground (app open)
   - [ ] Test in background (press home)
   - [ ] Test terminated (force quit app)

---

### 5. **Configure Notification Channels (Android)** ⏱️ 5 minutes

**Current Status:** Likely already configured, but verify.

**Action Required:**

Check `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest>
  <uses-permission android:name="android.permission.INTERNET"/>
  <uses-permission android:name="android.permission.VIBRATE"/>
  <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
  <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
  <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
  
  <application>
    <!-- ... -->
  </application>
</manifest>
```

---

### 6. **Test Firebase Cloud Messaging** ⏱️ 10 minutes

**Why:** Verify push notifications work from server.

**Action Required:**

1. Get FCM token:
```dart
import 'package:firebase_messaging/firebase_messaging.dart';

void printFCMToken() async {
  final token = await FirebaseMessaging.instance.getToken();
  print('FCM Token: $token');
}
```

2. Go to Firebase Console → Cloud Messaging
3. Send test notification to your token
4. Verify notification appears on device
5. Tap notification → verify deep linking works

---

## 🔵 OPTIONAL - Nice to Have

### 7. **Add Notification Settings UI** ⏱️ 1-2 hours

Allow users to customize notification preferences:

- Toggle notifications per type
- Set quiet hours
- Choose sound per type
- Enable/disable vibration

**Reference:** `lib/widgets/settings/notification_settings_widget.dart` (may already exist)

---

### 8. **Analytics for Notifications** ⏱️ 30 minutes

Track notification performance:

```dart
// Track notification sent
AnalyticsService.logEvent('notification_sent', {
  'type': notificationType.name,
  'priority': priority.name,
});

// Track notification opened
AnalyticsService.logEvent('notification_opened', {
  'type': notificationType.name,
  'screen': targetScreen,
});
```

---

### 9. **Localization** ⏱️ 2-3 hours

Translate notification messages:

```dart
// Instead of:
title: 'Achievement Unlocked!'

// Use:
title: AppLocalizations.of(context).achievementUnlocked
```

---

### 10. **A/B Testing** ⏱️ Variable

Test different notification strategies:
- Optimal timing (when to send reminders)
- Message wording (what gets more engagement)
- Sound preferences (which sounds users like)

---

## 📊 Current Status Summary

| Component | Status | Action Needed |
|-----------|--------|---------------|
| NotificationService (Core) | ✅ Complete | None |
| Helper Classes | ✅ Complete | None |
| Background Scheduler | ✅ Created | Initialize in main.dart |
| Testing Framework | ✅ Complete | Run on device |
| Sound Files | ❌ Missing | Add 6 audio files |
| Service Integration | ❌ Not Wired | Add notification calls |
| Documentation | ✅ Complete | None |

---

## 🎯 Immediate Action Plan (Next 1 Hour)

**Priority ranking for maximum impact:**

1. **Add Sound Files** (10 min) → Users will hear notifications
2. **Initialize Background Scheduler** (2 min) → Daily checks will run
3. **Test on Device** (15 min) → Verify everything works
4. **Wire StudyService** (15 min) → Most important service for users
5. **Wire AchievementService** (10 min) → High engagement feature

**After 1 hour, you'll have:**
- ✅ Sounds working
- ✅ Background jobs running
- ✅ Study notifications working
- ✅ Achievement notifications working
- ✅ Tested and verified

**Then continue with:**
- Wire remaining services (SocialService, AIService, etc.)
- Test all notification types
- Add notification settings UI

---

## 📚 Quick Reference

**Documentation:**
- `NOTIFICATION_INTEGRATION_CHECKLIST.md` - Step-by-step integration guide
- `NOTIFICATION_COMPLETE_SUMMARY.md` - High-level overview
- `NOTIFICATION_VISUAL_DIAGRAM.txt` - Visual system diagram

**Helper Classes:**
- `lib/utils/notification_integration.dart` - 30+ helper methods
- `lib/services/service_notifications.dart` - Service-specific helpers
- `lib/utils/notification_testing_helper.dart` - Testing utilities

**Background Jobs:**
- `lib/services/background_notification_scheduler.dart` - Daily checks

---

## ✅ Success Criteria

**You'll know you're done when:**

1. ✅ All 31 notification types send successfully
2. ✅ Sounds play on device
3. ✅ Tapping notifications navigates to correct screens
4. ✅ Background jobs run at scheduled times
5. ✅ Notifications appear in foreground, background, and terminated states
6. ✅ Users can customize notification preferences
7. ✅ FCM push notifications work from server

---

## 🚀 Get Started Now!

**Run this command first:**
```bash
cd /home/kali/Desktop/FLAIRE
./generate_sounds.sh
```

**Then edit main.dart and add:**
```dart
import 'services/background_notification_scheduler.dart';

// After line 75:
await BackgroundNotificationScheduler.initialize();
await BackgroundNotificationScheduler.registerPeriodicTasks();
```

**That's it to get started!** 🎉

Follow `NOTIFICATION_INTEGRATION_CHECKLIST.md` for the complete integration.

---

**Questions?** All documentation is in the project root. The system is production-ready and waiting for you to complete these final integration steps!
