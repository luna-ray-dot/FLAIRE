# ⚡ QUICK TEST GUIDE - Real-Time Features

## 🚀 5-MINUTE TESTING GUIDE

### Test 1: Presence Tracking (2 minutes)
```bash
# 1. Start the app
flutter run

# 2. Check Firestore Console
# Go to: user_presence collection
# Your user should appear with:
#   status: "online"
#   lastSeen: <current timestamp>

# 3. Background the app (home button)
# Check Firestore again:
#   status: "away"

# 4. Close the app completely
# Check Firestore again:
#   status: "offline"

✅ Pass: Status changes automatically
❌ Fail: Status stays the same
```

### Test 2: Friends Real-Time Status (2 minutes)
```bash
# 1. Open app → Go to Friends screen
# 2. You should see friends with:
#    - Green dot if online
#    - Activity text ("Studying Math", etc.)

# 3. On another device/account:
#    - Start a study session
#    - Check if first device shows "📚 Studying [subject]"

# 4. Close the second device app
#    - Check if first device shows offline status

✅ Pass: Status updates without refresh
❌ Fail: Need to manually refresh to see changes
```

### Test 3: Daily Goal Progress (1 minute)
```bash
# 1. Open app → Go to Profile screen
# 2. Check daily goal widget shows: "X/50 cards"

# 3. Complete 5 flashcards
#    - Return to Profile
#    - Counter should show: "(X+5)/50 cards"

# 4. Complete more flashcards until reaching 50
#    - Should see: "🎉 Daily Goal Reached!" notification
#    - Should hear completion sound
#    - Should feel haptic feedback

✅ Pass: Counter updates automatically
❌ Fail: Counter stays the same
```

## 🔍 FIRESTORE DATA VERIFICATION

### Check user_presence Collection
```javascript
// Expected document structure:
{
  "status": "online",              // or "away", "studying", "inBattle", "offline"
  "lastSeen": Timestamp,           // Server timestamp
  "currentActivity": "Studying",   // Optional
  "currentSubject": "Math",        // Optional (when studying)
  "updatedAt": Timestamp           // Server timestamp
}
```

### Check flashcard_sessions Collection  
```javascript
// Expected document for daily stats:
{
  "userId": "user123",
  "cardsReviewed": 25,             // Number of cards completed
  "completedAt": Timestamp,        // Must be today
  "deckId": "deck123",
  "subject": "Math"
}
```

### Check users Collection (streak)
```javascript
// Expected field for streak tracking:
{
  "currentStreak": 5,              // Should increment when goal reached
  "dailyGoal": 50,                 // User's goal (default 50)
  "lastStreakUpdate": Timestamp
}
```

## 🐛 COMMON ISSUES & FIXES

### Issue: Friends always show offline
```bash
Fix 1: Check PresenceManager is initialized
grep "PresenceManager" lib/main.dart
# Should see: PresenceManager().initialize();

Fix 2: Check user is authenticated
# User must be logged in for presence to work

Fix 3: Wait for indexes to build
firebase firestore:indexes
# All should show [ACTIVE] status
```

### Issue: Daily stats show 0 forever
```bash
Fix 1: Complete a flashcard session today
# Must have cardsReviewed > 0 in flashcard_sessions

Fix 2: Check flashcard_sessions collection
# Verify documents have:
#   - userId field
#   - completedAt field (today's date)
#   - cardsReviewed field (number > 0)

Fix 3: Check index is active
firebase firestore:indexes | grep flashcard_sessions
# Should show: [ACTIVE]
```

### Issue: "Missing index" error
```bash
Solution: Wait 5-10 minutes for indexes to build

Check status:
firebase firestore:indexes

If still building after 10 minutes:
firebase deploy --only firestore:indexes
```

## ✅ SUCCESS CRITERIA

### All Tests Pass When:
- [ ] App lifecycle changes presence status
- [ ] Friends screen shows real-time online status
- [ ] Friends screen shows activity ("Studying Math")
- [ ] Profile screen shows accurate daily count
- [ ] Daily goal celebration notification appears
- [ ] Counter updates without manual refresh
- [ ] No crashes or errors in console
- [ ] No "Missing index" errors

### Performance Checks:
- [ ] Friends screen loads in <1 second
- [ ] Profile screen loads in <1 second  
- [ ] Presence updates appear within 2 seconds
- [ ] Daily counter updates within 2 seconds
- [ ] No memory leaks (check after 5 minutes of use)

## 🎯 READY FOR PRODUCTION WHEN:
```
✅ All 3 tests pass
✅ Firestore data looks correct
✅ No console errors
✅ Performance is good
✅ No memory leaks
```

---

**Testing Time:** 5-10 minutes  
**Last Updated:** January 8, 2026  
**Next Step:** Run tests, then deploy! 🚀
