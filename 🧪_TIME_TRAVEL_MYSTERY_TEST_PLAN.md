# 🧪 TIME TRAVEL & MYSTERY GAME - TEST PLAN

## 📋 COMPREHENSIVE TESTING CHECKLIST

### ✅ PRE-TESTING SETUP

- [ ] Ensure internet connection is active
- [ ] Verify Gemini API key is configured
- [ ] Check Firebase/Firestore connection
- [ ] Sign in with test user account
- [ ] Open AI Tutor screen

---

## 🕰️ TIME TRAVEL MODE TESTS

### Test 1: Basic Time Travel Query
**Input:** `show map paris in 1789`

**Expected Results:**
- [ ] Loading animation appears ("Time Machine Activating...")
- [ ] AI generates historical context within 5-10 seconds
- [ ] Response includes:
  - [ ] Era name ("French Revolution Era")
  - [ ] Exact date range ("1789-1799")
  - [ ] Immersive description (3-4 sentences)
  - [ ] "What You See" section (5+ bullet points)
  - [ ] "Who Lived Here" section (historical figures)
  - [ ] "Major Events" section (events with dates)
  - [ ] "Daily Life" section (social classes, food, entertainment, dangers)
  - [ ] "Historical Changes" section (what changed, legacy)
  - [ ] "Survival Tips" section
  - [ ] "Then vs Now" comparisons
  - [ ] "Other Eras to Explore"
- [ ] XP notification: "+30 XP earned for time travel exploration!"
- [ ] Message scrolls to bottom
- [ ] No errors in console

### Test 2: Different Time Query Patterns

**Test 2a:** `rome during roman empire`
- [ ] Correctly parses "during" pattern
- [ ] Generates Roman Empire context

**Test 2b:** `tokyo in the 1960s`
- [ ] Handles decade format ("1960s")
- [ ] Generates 1960s Tokyo context

**Test 2c:** `visit ancient egypt`
- [ ] Handles "ancient" keyword
- [ ] Generates ancient Egypt context

**Test 2d:** `explore medieval london`
- [ ] Handles "medieval" keyword
- [ ] Generates medieval London context

### Test 3: Edge Cases

**Test 3a:** Invalid location
**Input:** `show map xyzabc in 1800`
- [ ] Handles gracefully
- [ ] Shows error message or best-effort context

**Test 3b:** Future date
**Input:** `show map paris in 2100`
- [ ] Handles gracefully
- [ ] May show error or speculative content

**Test 3c:** Very old date
**Input:** `show map mesopotamia in 3000 BC`
- [ ] Handles BC dates
- [ ] Generates ancient context

### Test 4: XP Award Integration
- [ ] Open Firestore console
- [ ] Navigate to `users/{userId}/xp_history`
- [ ] Verify new entry with:
  - [ ] `xp: 30`
  - [ ] `reason: "Time Travel: Explored [location] in [time]"`
  - [ ] `timestamp` (server timestamp)

---

## 🕵️ MYSTERY LOCATION GAME TESTS

### Test 5: Mystery Game Start Flow

**Input:** `mystery game`

**Expected Results:**
- [ ] Dialog opens immediately
- [ ] Dialog shows title: "🕵️ Mystery Location Challenge"
- [ ] Four difficulty buttons displayed:
  - [ ] 🟢 Easy (50-200 XP)
  - [ ] 🟡 Medium (100-400 XP)
  - [ ] 🔴 Hard (200-800 XP)
  - [ ] 💀 Expert (400-1600 XP)
- [ ] User stats section displays:
  - [ ] Current streak
  - [ ] Best streak
  - [ ] Total solved
  - [ ] Accuracy percentage
  - [ ] Total XP earned
- [ ] Cancel button works

### Test 6: Easy Difficulty Game

**Action:** Click "Easy" button

**Expected Results:**
- [ ] Dialog closes
- [ ] Loading message appears
- [ ] AI generates mystery location (5-10 seconds)
- [ ] Loading message disappears
- [ ] Game start message displays:
  - [ ] "MYSTERY LOCATION CHALLENGE" header
  - [ ] Difficulty: EASY
  - [ ] Guesses: 5
  - [ ] Timer: Started
  - [ ] First 3 clues visible
  - [ ] Instructions (guess, "hint", "skip")

### Test 7: Clue Reveal System

**Test 7a:** Type `hint`
- [ ] AI reveals clue #4
- [ ] Clue counter updates: "Clues revealed: 4/7"
- [ ] Prompt to guess appears

**Test 7b:** Type `hint` again
- [ ] AI reveals clue #5
- [ ] Clue counter updates: "Clues revealed: 5/7"

**Test 7c:** Type `hint` repeatedly until all 7 clues shown
- [ ] All clues revealed
- [ ] Message: "No more clues available! Make your guess!"

### Test 8: Wrong Answer Handling

**Action:** Type incorrect location name

**Expected Results:**
- [ ] User message appears with guess
- [ ] AI responds with:
  - [ ] "❌ Not quite! Try again."
  - [ ] Hint message (e.g., "Right continent!" if applicable)
  - [ ] Guesses remaining counter decrements
- [ ] Game continues
- [ ] No XP awarded

### Test 9: Correct Answer - Full Flow

**Setup:** Start Medium difficulty mystery

**Actions:**
1. Type correct answer after 3 clues in ~30 seconds

**Expected Results:**
- [ ] User message appears with correct answer
- [ ] AI responds with:
  - [ ] Success message ("🎯 GREAT JOB! You figured it out!")
  - [ ] Answer confirmation
  - [ ] Time spent display
  - [ ] Clues used display
  - [ ] Streak update
  - [ ] XP earned display (verify calculation)
  - [ ] Fun facts about location
  - [ ] "Play again" prompt
- [ ] Game session ends (can start new game)

### Test 10: XP Calculation Verification

**Test 10a:** Medium Difficulty, Perfect Score
- Start Medium mystery (100 base XP)
- Use only 3 clues (2.0x multiplier)
- Answer in < 30 seconds (+50 XP speed bonus)
- First guess correct (+50 XP first try bonus)
- 5-day streak (1.5x multiplier)
- **Expected XP:** (100 × 2.0 + 50 + 50) × 1.5 = 375 XP
- [ ] Verify displayed XP matches calculation

**Test 10b:** Easy Difficulty, Many Clues
- Start Easy mystery (50 base XP)
- Use all 7 clues (0.8x multiplier)
- Answer in > 60 seconds (no speed bonus)
- Multiple guesses (no first try bonus)
- No streak (1.0x multiplier)
- **Expected XP:** (50 × 0.8) × 1.0 = 40 XP
- [ ] Verify displayed XP matches calculation

### Test 11: Streak System

**Test 11a:** First Game Ever
- [ ] Current streak: 0
- [ ] After completing: Current streak: 1
- [ ] Firestore updated

**Test 11b:** Second Game Same Day
- [ ] Current streak: Still 1 (no increase)
- [ ] Total solved: Increments

**Test 11c:** Game Next Day
- [ ] Current streak: 2
- [ ] Best streak: 2 (if new record)

**Test 11d:** Skip a Day
- [ ] Current streak: Reset to 0
- [ ] Best streak: Remains unchanged

### Test 12: Game Over - Out of Guesses

**Setup:** Start Hard mystery (3 guesses)

**Actions:**
1. Make 3 wrong guesses

**Expected Results:**
- [ ] After 3rd wrong guess:
  - [ ] "❌ Out of guesses!" message
  - [ ] Correct answer revealed
  - [ ] "Better luck next time!" message
  - [ ] Game ends
  - [ ] No XP awarded
  - [ ] Streak not broken (participation counts)

### Test 13: Skip Game

**Action:** Type `skip`

**Expected Results:**
- [ ] "Game skipped!" message
- [ ] Correct answer revealed
- [ ] No XP awarded
- [ ] Game ends immediately
- [ ] Can start new game

### Test 14: Multiple Consecutive Games

**Actions:**
1. Complete Easy mystery
2. Type `mystery game` again
3. Complete Medium mystery
4. Type `mystery game` again
5. Complete Hard mystery

**Expected Results:**
- [ ] Each game starts fresh
- [ ] Stats update correctly
- [ ] Total solved: +3
- [ ] Total XP: Sum of all games
- [ ] Accuracy updates

### Test 15: Statistics Persistence

**Actions:**
1. Complete a mystery game
2. Close app
3. Reopen app
4. Type `mystery game`

**Expected Results:**
- [ ] Dialog shows previous stats
- [ ] Streak maintained (if same day)
- [ ] Total solved count correct
- [ ] Total XP correct

---

## 🔥 FIRESTORE VERIFICATION TESTS

### Test 16: Mystery Game Firestore Storage

**After completing a game, verify:**

**Path:** `users/{userId}/mystery_games/{gameId}`
- [ ] Document exists
- [ ] Fields:
  - [ ] `location`: Correct answer
  - [ ] `difficulty`: Selected difficulty
  - [ ] `cluesUsed`: Number of clues revealed
  - [ ] `guesses`: Array of user guesses
  - [ ] `xpEarned`: XP amount
  - [ ] `completedAt`: Timestamp
  - [ ] `timeSpent`: Seconds
  - [ ] `isCorrect`: true/false

### Test 17: Mystery Stats Firestore Storage

**Path:** `users/{userId}/game_stats/mystery_location`
- [ ] Document exists
- [ ] Fields update correctly:
  - [ ] `totalSolved`: Increments
  - [ ] `totalAttempted`: Increments
  - [ ] `currentStreak`: Correct value
  - [ ] `bestStreak`: Correct value
  - [ ] `totalXPEarned`: Accumulates
  - [ ] `easySolved`, `mediumSolved`, `hardSolved`, `expertSolved`
  - [ ] `bestCluesUsed`: Updates if new record
  - [ ] `lastPlayed`: Current timestamp
  - [ ] `updatedAt`: Current timestamp

---

## 🐛 ERROR HANDLING TESTS

### Test 18: Network Disconnection

**Actions:**
1. Disconnect internet
2. Type `show map paris in 1789`

**Expected Results:**
- [ ] Error message displays
- [ ] User-friendly explanation
- [ ] No app crash
- [ ] Can retry when connection restored

### Test 19: AI Service Unavailable

**Actions:**
1. Temporarily remove/invalidate Gemini API key
2. Type `mystery game` and select difficulty

**Expected Results:**
- [ ] Error message displays
- [ ] Graceful failure
- [ ] No app crash
- [ ] Clear explanation to user

### Test 20: Firestore Write Failure

**Actions:**
1. Revoke Firestore write permissions
2. Complete a mystery game

**Expected Results:**
- [ ] Game completes normally
- [ ] XP display still works
- [ ] Error logged (check console)
- [ ] No user-facing crash

---

## 🎨 UI/UX VERIFICATION TESTS

### Test 21: Dialog UI Quality

**Mystery Game Dialog:**
- [ ] Glassmorphic design applied
- [ ] All buttons styled correctly
- [ ] Icons render properly
- [ ] Text readable
- [ ] Responsive to different screen sizes
- [ ] Animations smooth
- [ ] No UI overflow
- [ ] Cancel button accessible

### Test 22: Message Formatting

**Time Travel Messages:**
- [ ] Headers bold and prominent
- [ ] Bullet points formatted
- [ ] Sections clearly separated
- [ ] Emojis render correctly
- [ ] No text cutoff
- [ ] Scrollable if long

**Mystery Game Messages:**
- [ ] Clues numbered correctly
- [ ] Success/fail messages styled
- [ ] XP display highlighted
- [ ] Instructions clear

### Test 23: Auto-Scroll Behavior

**Actions:**
1. Type long time travel query
2. Wait for response

**Expected Results:**
- [ ] Chat auto-scrolls to bottom
- [ ] New messages visible
- [ ] User doesn't need manual scroll

---

## ⚡ PERFORMANCE TESTS

### Test 24: Response Time

**Time Travel:**
- [ ] Loading appears within 100ms
- [ ] AI response within 5-10 seconds
- [ ] Total interaction < 15 seconds

**Mystery Game:**
- [ ] Dialog opens instantly
- [ ] Game generation < 10 seconds
- [ ] Clue reveals instant
- [ ] Answer verification instant

### Test 25: Memory Usage

**Actions:**
1. Play 10 mystery games in a row
2. Monitor app memory

**Expected Results:**
- [ ] No memory leaks
- [ ] App responsive
- [ ] No slowdown

---

## 🏆 INTEGRATION TESTS

### Test 26: Concurrent Features

**Actions:**
1. Start mystery game
2. While game active, type regular AI question
3. Return to mystery game

**Expected Results:**
- [ ] Mystery game state preserved
- [ ] Can answer regular questions
- [ ] Can continue mystery after
- [ ] No state conflicts

### Test 27: Multiple Users

**Actions:**
1. Sign in as User A
2. Complete mystery game
3. Sign out
4. Sign in as User B
5. Start mystery game

**Expected Results:**
- [ ] Each user has independent stats
- [ ] No data leakage
- [ ] Correct user ID in Firestore

---

## ✅ FINAL VERIFICATION

### Test 28: End-to-End Happy Path

**Complete Flow:**
1. Sign in
2. Open AI Tutor
3. Type `"show map paris in 1789"`
4. Verify time travel works
5. Type `"mystery game"`
6. Select Medium
7. Solve mystery correctly
8. Check stats
9. Play again
10. Check Firestore data

**All Steps Should:**
- [ ] Execute without errors
- [ ] Display correctly
- [ ] Award XP properly
- [ ] Update stats correctly
- [ ] Persist to Firestore

---

## 📊 TEST RESULTS SUMMARY

**After completing all tests, verify:**

**Time Travel Mode:**
- [ ] ✅ All query patterns work
- [ ] ✅ XP awarded correctly
- [ ] ✅ Firestore integration works
- [ ] ✅ Error handling robust
- [ ] ✅ UI/UX excellent

**Mystery Game:**
- [ ] ✅ All difficulties work
- [ ] ✅ Clue system functional
- [ ] ✅ Guess/hint/skip work
- [ ] ✅ XP calculation accurate
- [ ] ✅ Streak tracking works
- [ ] ✅ Stats persist correctly
- [ ] ✅ Leaderboard ready
- [ ] ✅ Error handling robust
- [ ] ✅ UI/UX excellent

**Overall Quality:**
- [ ] ✅ 0 compilation errors
- [ ] ✅ 0 runtime errors
- [ ] ✅ Production-ready
- [ ] ✅ User-friendly
- [ ] ✅ Engaging and fun

---

## 🚀 READY FOR PRODUCTION

Once all tests pass:
- [ ] Deploy to production
- [ ] Monitor error logs
- [ ] Gather user feedback
- [ ] Track engagement metrics
- [ ] Plan future enhancements

---

## 📝 TEST LOG TEMPLATE

```
Date: ____________
Tester: ____________
Device: ____________
OS Version: ____________

Tests Passed: ___/28
Tests Failed: ___/28

Failed Tests:
1. ________________
2. ________________

Issues Found:
1. ________________
2. ________________

Notes:
_________________________________
_________________________________
```

---

**Happy Testing!** 🧪✨
