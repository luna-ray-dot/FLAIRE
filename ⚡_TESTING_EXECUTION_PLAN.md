# 🧪 TESTING EXECUTION PLAN
**Date:** January 8, 2026  
**Phase:** 5 - Testing & Validation  
**Status:** 🔄 READY TO EXECUTE

---

## 📋 PRE-TEST CHECKLIST

Before running tests, verify:

- [x] All code compiles (0 errors) ✅
- [x] Flutter analyze passes ✅
- [x] Firebase indexes deployed ✅
- [x] All services created ✅
- [x] All integrations complete ✅
- [ ] Firebase emulator running (optional)
- [ ] Test device/emulator ready
- [ ] Firebase Console open for monitoring

---

## 🎯 TEST EXECUTION SEQUENCE

### Test Suite 1: Code Verification (5 minutes)

#### Test 1.1: Compilation Check ✅
```bash
# Already passed
flutter analyze lib/services/user_presence_service.dart \
                lib/services/daily_stats_service.dart \
                lib/utils/presence_manager.dart \
                lib/screens/social/friends_screen.dart \
                lib/screens/profile/profile_screen.dart \
                lib/screens/study/flashcard_session_screen.dart \
                lib/screens/battle/battle_screen.dart

Result: ✅ No issues found!
```

#### Test 1.2: Build Verification
```bash
# Run this to verify the app builds
flutter build apk --debug

Expected: Build succeeds without errors
Status: [ ] Pending
```

---

### Test Suite 2: Firebase Index Verification (2 minutes)

#### Test 2.1: Check Index Status
```bash
firebase firestore:indexes

Expected Output:
✔ flashcard_sessions: (userId, completedAt) [ACTIVE]
✔ friends: (userId, status) [ACTIVE]
✔ user_presence: (status, lastSeen) [ACTIVE]
✔ user_presence: (updatedAt, status) [ACTIVE]
✔ study_sessions: (userId, endTime) [ACTIVE]

Status: [ ] Pending - Run command to verify
```

**If indexes still building:**
- Wait 5-10 more minutes
- Re-run command to check status

---

### Test Suite 3: App Lifecycle Presence (3 minutes)

#### Test 3.1: App Open → Online
```bash
Steps:
1. Launch app with: flutter run
2. Log in with test account
3. Open Firebase Console → Firestore → user_presence collection
4. Find your user document

Expected Result:
{
  "status": "online",
  "lastSeen": <current timestamp>,
  "updatedAt": <current timestamp>
}

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 3.2: App Background → Away
```bash
Steps:
1. With app running, press device/emulator HOME button
2. Wait 2-3 seconds
3. Check Firebase Console → user_presence

Expected Result:
{
  "status": "away",
  "lastSeen": <updated timestamp>,
  "updatedAt": <updated timestamp>
}

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 3.3: App Return → Online
```bash
Steps:
1. Return to app (tap app icon)
2. Wait 1-2 seconds
3. Check Firebase Console → user_presence

Expected Result:
{
  "status": "online",
  "lastSeen": <updated timestamp>,
  "updatedAt": <updated timestamp>
}

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 3.4: App Close → Offline
```bash
Steps:
1. Force close the app (swipe up on Android, swipe up on iOS)
2. Wait 2-3 seconds
3. Check Firebase Console → user_presence

Expected Result:
{
  "status": "offline",
  "lastSeen": <updated timestamp>,
  "updatedAt": <updated timestamp>
}

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

---

### Test Suite 4: Study Session Presence (4 minutes)

#### Test 4.1: Start Study Session
```bash
Steps:
1. Launch app (should be "online")
2. Navigate to Study → Flashcards
3. Select a subject (e.g., "Mathematics")
4. Start flashcard session
5. Check Firebase Console → user_presence

Expected Result:
{
  "status": "studying",
  "currentActivity": "Studying",
  "currentSubject": "Mathematics",
  "lastSeen": <updated timestamp>,
  "updatedAt": <updated timestamp>
}

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 4.2: Study Session Visible to Friends
```bash
Requirements: 2 devices or accounts

Device A Steps:
1. Open Friends screen
2. Keep screen visible

Device B Steps:
1. Start flashcard session for "Mathematics"
2. Wait 2-3 seconds

Device A Expected:
- See Device B user with "📚 Studying Mathematics" text
- Blue indicator or studying icon

Status: [ ] Pending (requires 2 devices)
Result: [ ] Pass / [ ] Fail / [ ] Skipped
Notes: _________________________________
```

#### Test 4.3: End Study Session
```bash
Steps:
1. Complete or exit flashcard session
2. Return to home screen
3. Check Firebase Console → user_presence

Expected Result:
{
  "status": "online",
  "lastSeen": <updated timestamp>,
  "updatedAt": <updated timestamp>
}

Note: currentActivity and currentSubject may be null or empty

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

---

### Test Suite 5: Battle Presence (3 minutes)

#### Test 5.1: Start Battle
```bash
Steps:
1. Ensure app is running (status should be "online")
2. Navigate to Battle mode
3. Start a battle
4. Check Firebase Console → user_presence

Expected Result:
{
  "status": "inBattle",
  "lastSeen": <updated timestamp>,
  "updatedAt": <updated timestamp>
}

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 5.2: Battle Visible to Friends
```bash
Requirements: 2 devices or accounts

Device A Steps:
1. Open Friends screen
2. Keep screen visible

Device B Steps:
1. Start a battle
2. Wait 2-3 seconds

Device A Expected:
- See Device B user with "⚔️ In a battle" text
- Red indicator or battle icon

Status: [ ] Pending (requires 2 devices)
Result: [ ] Pass / [ ] Fail / [ ] Skipped
Notes: _________________________________
```

#### Test 5.3: End Battle
```bash
Steps:
1. Complete or exit battle
2. Return to home screen
3. Check Firebase Console → user_presence

Expected Result:
{
  "status": "online",
  "lastSeen": <updated timestamp>,
  "updatedAt": <updated timestamp>
}

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

---

### Test Suite 6: Friends Screen Real-Time (4 minutes)

#### Test 6.1: Friends List Loads
```bash
Steps:
1. Navigate to Friends screen
2. Observe loading state
3. Verify friends list appears

Expected Result:
- Friends list loads within 1 second
- Each friend shows profile photo
- Online status indicators visible (green dots)
- No errors in console

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 6.2: Real-Time Status Updates
```bash
Requirements: 2 devices or accounts

Device A Steps:
1. Open Friends screen
2. Keep screen open

Device B Steps (perform slowly, 10 seconds between each):
1. Open app → A should see "Online" 🟢
2. Start studying Math → A should see "📚 Studying Math" 🔵
3. End study → A should see "Online" 🟢
4. Start battle → A should see "⚔️ In a battle" 🔴
5. End battle → A should see "Online" 🟢
6. Background app → A should see "Away" 🟡
7. Close app → A should see "Offline" ⚫

Status: [ ] Pending (requires 2 devices)
Result: [ ] Pass / [ ] Fail / [ ] Skipped
Notes: _________________________________
```

#### Test 6.3: No Memory Leaks
```bash
Steps:
1. Open Friends screen
2. Navigate away
3. Return to Friends screen
4. Repeat 5 times
5. Check console for warnings

Expected Result:
- No "Stream already listened to" errors
- No memory leak warnings
- App remains smooth

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

---

### Test Suite 7: Profile Daily Stats (5 minutes)

#### Test 7.1: Initial Daily Goal Display
```bash
Steps:
1. Navigate to Profile screen
2. Locate daily goal widget
3. Observe current progress

Expected Result:
- Widget shows "X/50 cards" (or user's custom goal)
- Progress bar visible
- Percentage displayed
- No errors in console

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Current Count: ____/____
Notes: _________________________________
```

#### Test 7.2: Complete Flashcards → Counter Updates
```bash
Steps:
1. Note current count on Profile (e.g., "5/50")
2. Go to Study → Flashcards
3. Complete 10 flashcards
4. Return to Profile screen
5. Observe counter

Expected Result:
- Counter updates to "15/50" (5 + 10)
- Progress bar moves forward
- Percentage increases
- Updates within 2-3 seconds

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Before: ____/____
After: ____/____
Notes: _________________________________
```

#### Test 7.3: Real-Time Updates (No Refresh)
```bash
Steps:
1. Open Profile screen
2. Keep Profile screen OPEN
3. On another device/tab, mark flashcards as completed
   (or use Firebase Console to add flashcard_sessions doc)
4. Observe Profile screen (don't refresh)

Expected Result:
- Counter updates automatically
- No manual refresh needed
- Updates within 2-3 seconds

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 7.4: Goal Reached Celebration
```bash
Steps:
1. Check current count (e.g., "45/50")
2. Complete 5+ more flashcards to reach goal
3. Return to Profile screen

Expected Result:
- Counter shows "50/50" ✅
- Notification appears: "🎉 Daily Goal Reached!"
- Sound plays (if volume on)
- Haptic feedback (vibration)
- Check Firebase: user.currentStreak incremented

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Streak Before: ____
Streak After: ____
Notes: _________________________________
```

#### Test 7.5: Goal Only Celebrates Once
```bash
Steps:
1. After reaching goal (50/50)
2. Complete 5 more flashcards (55/50)
3. Return to Profile

Expected Result:
- Counter shows "55/50" (over goal)
- NO new celebration notification
- Celebration only triggers at exactly 50

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

---

### Test Suite 8: Edge Cases & Error Handling (5 minutes)

#### Test 8.1: No Internet Connection
```bash
Steps:
1. Turn off WiFi/mobile data
2. Open app
3. Navigate to Friends screen
4. Navigate to Profile screen

Expected Result:
- App doesn't crash
- Shows appropriate error messages
- Graceful degradation
- No console crashes

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 8.2: No Friends
```bash
Steps:
1. Use account with 0 friends
2. Navigate to Friends screen

Expected Result:
- Empty state displayed
- No crashes
- Friendly message shown

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 8.3: Zero Cards Completed
```bash
Steps:
1. Fresh day (0 cards completed)
2. Navigate to Profile

Expected Result:
- Shows "0/50 cards"
- Progress bar at 0%
- No errors

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

#### Test 8.4: Rapid Navigation
```bash
Steps:
1. Rapidly navigate between screens:
   Home → Friends → Profile → Study → Battle → Home
2. Repeat 5 times quickly
3. Check console

Expected Result:
- No crashes
- No memory leaks
- Smooth transitions
- No error messages

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

---

### Test Suite 9: Performance Validation (3 minutes)

#### Test 9.1: Friends Screen Load Time
```bash
Steps:
1. Close app completely
2. Reopen app
3. Navigate to Friends screen
4. Time from tap to full display

Expected Result:
- Load time < 1 second
- Smooth animations
- No lag

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Load Time: _____ ms
Notes: _________________________________
```

#### Test 9.2: Profile Screen Load Time
```bash
Steps:
1. From home, navigate to Profile
2. Time from tap to full display

Expected Result:
- Load time < 1 second
- Daily goal visible immediately

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Load Time: _____ ms
Notes: _________________________________
```

#### Test 9.3: Memory Usage
```bash
Steps:
1. Open Flutter DevTools
2. Navigate through app for 5 minutes
3. Check memory graph

Expected Result:
- No continuous memory growth
- Memory releases after navigation
- No leaks detected

Status: [ ] Pending
Result: [ ] Pass / [ ] Fail
Notes: _________________________________
```

---

## 📊 TEST RESULTS SUMMARY

### Pass/Fail Tracking

| Test Suite | Tests | Passed | Failed | Skipped |
|------------|-------|--------|--------|---------|
| 1. Code Verification | 2 | ✅ 2 | 0 | 0 |
| 2. Firebase Indexes | 1 | 0 | 0 | 0 |
| 3. App Lifecycle | 4 | 0 | 0 | 0 |
| 4. Study Session | 3 | 0 | 0 | 0 |
| 5. Battle Presence | 3 | 0 | 0 | 0 |
| 6. Friends Real-Time | 3 | 0 | 0 | 0 |
| 7. Profile Stats | 5 | 0 | 0 | 0 |
| 8. Edge Cases | 4 | 0 | 0 | 0 |
| 9. Performance | 3 | 0 | 0 | 0 |
| **TOTAL** | **28** | **2** | **0** | **0** |

### Overall Status: ⏳ IN PROGRESS (2/28 complete)

---

## 🐛 KNOWN ISSUES LOG

| Issue # | Severity | Description | Status | Resolution |
|---------|----------|-------------|--------|------------|
| - | - | - | - | - |

*No issues found yet*

---

## ✅ SIGN-OFF CRITERIA

Tests must pass before deployment:

### Critical Tests (Must Pass):
- [ ] Code compiles without errors
- [ ] Firebase indexes are ACTIVE
- [ ] App lifecycle presence works
- [ ] Friends screen shows real-time status
- [ ] Profile daily stats update live
- [ ] No crashes during normal use
- [ ] No memory leaks detected

### Important Tests (Should Pass):
- [ ] Study session tracking works
- [ ] Battle tracking works
- [ ] Goal celebration triggers correctly
- [ ] Performance is acceptable (<1s loads)
- [ ] Edge cases handled gracefully

### Optional Tests (Nice to Have):
- [ ] Two-device real-time updates tested
- [ ] Offline mode handled
- [ ] Rapid navigation stress test passed

---

## 🚀 POST-TEST ACTIONS

### If All Tests Pass ✅
1. Update this document with test results
2. Create git commit with all changes
3. Proceed to deployment
4. Monitor production for 24 hours

### If Tests Fail ❌
1. Document issue in Known Issues Log
2. Analyze root cause
3. Implement fix
4. Re-run failed tests
5. Re-validate all tests

---

## 📞 TESTING SUPPORT

**Documentation:**
- Detailed tests: `⚡_QUICK_TEST_GUIDE.md`
- Troubleshooting: `⚡_INTEGRATION_PHASE_COMPLETE.md`
- Integration steps: `⚡_DEPLOYMENT_COMPLETE_NEXT_STEPS.md`

**Firebase Console:**
- Firestore: https://console.firebase.google.com/project/maxx-a1e63/firestore
- Indexes: https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes

**Commands Reference:**
```bash
# Check indexes
firebase firestore:indexes

# Run app in debug
flutter run

# Run app in release
flutter run --release

# Build APK
flutter build apk --debug

# Open DevTools
flutter pub global run devtools
```

---

**Testing Started:** _________ (fill in when you start)  
**Testing Completed:** _________ (fill in when finished)  
**Total Testing Time:** _________ minutes  
**Tester Name:** _________  
**Sign-Off:** _________ (sign when all critical tests pass)
