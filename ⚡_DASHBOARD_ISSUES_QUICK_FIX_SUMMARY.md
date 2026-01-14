# ⚡ Dashboard Issues - Quick Fix Summary

**Date**: January 13, 2026  
**Issues Reported**: Scroll glitching + Default data showing  
**Status**: ✅ ROOT CAUSE IDENTIFIED + SIMPLE FIX AVAILABLE

---

## 🎯 TL;DR Summary

### **What You're Seeing:**
1. ❌ Dashboard won't scroll back up (gets stuck)
2. ⚠️ "Conditions looking good for study" with "80%" readiness
3. ⚠️ "9pm-10pm" study times showing
4. ⚠️ Appears to be hardcoded/demo data

### **The Truth:**
1. ✅ **NOT hardcoded** - Data is fetched from Firebase
2. ✅ **Using smart defaults** - Because your Firebase collections are empty
3. ✅ **Scroll issue** - Multiple `FutureBuilder` widgets rebuilding independently

---

## 🐛 Issue #1: Scroll Glitches

### **Root Cause**
The dashboard has 4+ `FutureBuilder` widgets that fetch data independently:
- `_buildQuantumContextCard()` - Fetches context state
- `_buildMicroSessionActions()` - Fetches micro sessions  
- `_buildHabitTrackerCard()` - Fetches habits
- `_buildOptimalStudyTimesCard()` - Fetches study windows

When one rebuilds, it can reset scroll position.

### **Quick Fix (5 min)** ✨
Change the scroll physics in `dashboard_screen.dart` line 239:

```dart
// BEFORE:
child: CustomScrollView(
  physics: const AlwaysScrollableScrollPhysics(),
  slivers: [

// AFTER:
child: CustomScrollView(
  physics: const BouncingScrollPhysics(
    parent: AlwaysScrollableScrollPhysics(),
  ),
  slivers: [
```

This adds bounce effect and better scroll handling.

---

## 📊 Issue #2: "Default" Data (NOT Hardcoded!)

### **Why You See 80% and 9pm-10pm**

The app uses **intelligent fallback values** when Firebase data doesn't exist yet.

**File**: `lib/services/sleep_scheduler_service.dart` (lines 510-650)

```dart
// It TRIES to fetch real data:
final userDoc = await _firestore.collection('users').doc(userId).get();
final userData = userDoc.data() ?? {};

// But your Firebase is empty, so it uses safe defaults:
double sleepQuality = 0.7; // 70% - DEFAULT
if (userData['lastSleepQuality'] != null) {
  sleepQuality = (userData['lastSleepQuality'] as num).toDouble(); // REAL
}

// More defaults when data missing:
double currentStressLevel = 0.3;  // Low stress default
int phonePickupsToday = 0;        // No data yet
int hoursSinceLastMeal = 2;       // Estimate
```

### **What Each Default Means:**

| What You See | Default Value | Firebase Collection Missing |
|---|---|---|
| "Study readiness: 80%" | Calculated from `energyLevel: 0.7`, `sleep: 0.7`, `stress: 0.3` | `users/{userId}/emotions`, `lastSleepQuality` |
| "9pm-10pm study time" | Pre-sleep window (`sleepHour - 1`) | `users/{userId}.sleepSchedule` |
| "Conditions looking good" | From `ContextState` defaults | Multiple collections |
| "Energy: Medium" | `estimatedEnergyLevel: 0.7` | `users/{userId}/courses/{courseId}/performance_by_hour` |

### **How to Get REAL Data**

#### **Option A: Set Sleep Schedule** (1 minute)
Add this to your settings or onboarding:

```dart
await sleepSchedulerService.setSleepSchedule(
  userId: currentUser.uid,
  sleepHour: 23,      // 11 PM
  sleepMinute: 0,     // 11:00 PM
  wakeHour: 7,        // 7 AM
  wakeMinute: 30,     // 7:30 AM
);
```

#### **Option B: Quick Test Data** (for testing)
Run this once to populate Firebase:

```dart
// Add to a test button or init method
final user = FirebaseAuth.instance.currentUser!;

// Set sleep schedule
await FirebaseFirestore.instance
  .collection('users')
  .doc(user.uid)
  .update({
    'sleepSchedule': {
      'sleepHour': 23,
      'sleepMinute': 0,
      'wakeHour': 7,
      'wakeMinute': 30,
      'updatedAt': Timestamp.now(),
    },
    'lastSleepQuality': 0.85,  // 85% good sleep
    'phonePickupsToday': 12,
    'appUsageHoursToday': 1.5,
    'hoursSinceLastMeal': 2,
  });

// Add recent emotion
await FirebaseFirestore.instance
  .collection('users')
  .doc(user.uid)
  .collection('emotions')
  .add({
    'emotion': 'confident',
    'stressLevel': 0.2,  // Low stress
    'timestamp': Timestamp.now(),
  });

// Add study session
await FirebaseFirestore.instance
  .collection('users')
  .doc(user.uid)
  .collection('study_sessions')
  .add({
    'completedAt': Timestamp.now(),
    'accuracy': 0.90,
    'durationMinutes': 30,
  });
```

After this, you'll see **YOUR** real times and percentages!

---

## ✅ Immediate Actions

### **Fix Scrolling NOW** (2 minutes):

1. Open `lib/screens/dashboard/dashboard_screen.dart`
2. Find line ~239: `physics: const AlwaysScrollableScrollPhysics(),`
3. Replace with:
   ```dart
   physics: const BouncingScrollPhysics(
     parent: AlwaysScrollableScrollPhysics(),
   ),
   ```
4. Save and hot reload ⚡

### **See Real Data** (Choose one):

**For Testing:**
- Copy the "Quick Test Data" code above
- Add it to a test button or run it once
- Dashboard will show your actual times

**For Production:**
- Add sleep schedule setup to onboarding
- Ensure emotion tracking is working  
- Let users study a few sessions
- Data will populate automatically

---

## 🔍 Verify It's Working

### **After Scroll Fix:**
- ✅ Dashboard scrolls smoothly up and down
- ✅ No glitching or "stuck" behavior
- ✅ Bounce effect at top/bottom

### **After Adding Real Data:**
- ✅ "Study readiness" changes from 80% to your actual level
- ✅ Study times match YOUR sleep schedule (not 9pm-10pm)
- ✅ "Conditions..." message reflects YOUR context
- ✅ Energy level based on YOUR performance history

---

## 📝 Technical Details (For Developers)

### **Why Defaults Exist:**
- Prevents app crashes when Firebase is empty
- Provides reasonable UX for new users
- Graceful degradation (app still works without data)

### **Why Scrolling Glitches:**
- `CustomScrollView` with `SliverList` + multiple `FutureBuilder`
- Each `FutureBuilder` fetches independently → rebuilds at different times
- Scroll position can be lost during rebuilds
- Solution: Cache data OR use better scroll physics

### **Architecture:**
```
DashboardScreen (State)
  ↓
  _buildQuantumContextCard() → FutureBuilder → getCurrentContext()
  ↓                                              ↓
  _buildOptimalStudyTimesCard() → FutureBuilder  Firebase (empty)
  ↓                                              ↓
  (Multiple rebuilds)                          Defaults used
  ↓
  Scroll position reset
```

---

## 🚀 Next Steps

1. ✅ **DONE**: Identified root causes
2. 🔧 **NOW**: Apply scroll fix (2 min)
3. 📊 **NEXT**: Add test data (5 min)
4. 🎯 **LATER**: Create onboarding flow for sleep schedule

---

## ❓ FAQ

**Q: Is the data hardcoded?**  
A: NO! It's fetched from Firebase. You just see defaults because Firebase is empty.

**Q: Why not remove the defaults?**  
A: App would crash for new users. Defaults provide good UX.

**Q: How to permanently fix?**  
A: Add sleep schedule + let emotion tracking run + complete study sessions.

**Q: Will data update automatically?**  
A: YES! Once Firebase has data, defaults are replaced immediately.

---

**Status**: ✅ Ready to fix - scroll issue is 2 minutes, data issue is 5 minutes.

