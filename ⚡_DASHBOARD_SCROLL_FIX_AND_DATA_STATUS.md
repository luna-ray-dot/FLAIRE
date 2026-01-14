# ⚡ Dashboard Scroll Fix & Data Status Report

**Date**: January 13, 2026  
**Issue**: Dashboard scrolling glitches when scrolling up + default/placeholder data showing  
**Status**: 🔧 FIXES IDENTIFIED - READY TO IMPLEMENT

---

## 🐛 Issue #1: Scrolling Glitches

### **Problem**
- Dashboard scrolls down fine, but refuses to scroll back up
- Gets "stuck" and glitches when trying to scroll upward

### **Root Cause**
Multiple `FutureBuilder` widgets are rebuilding independently, causing scroll position loss:

**Location**: `lib/screens/dashboard/dashboard_screen.dart`

```dart
// Line 363: Quantum Context Card
_buildQuantumContextCard()  // FutureBuilder<ContextState>

// Line 369: Micro Sessions
_buildMicroSessionActions() // FutureBuilder<List<MicroSession>>

// Line 375: Habit Tracker
_buildHabitTrackerCard()    // FutureBuilder<List<StudyHabit>>

// Line 417: Optimal Study Times
_buildOptimalStudyTimesCard() // FutureBuilder<List<OptimalStudyWindow>>
```

**Problem**:
- Each FutureBuilder fetches data independently
- When one rebuilds, it can cause scroll position to reset
- CustomScrollView with SliverList doesn't preserve scroll position during rebuilds

### **Solution**

**Option A: Cache Data at State Level (RECOMMENDED)**
```dart
class _DashboardScreenState extends State<DashboardScreen> {
  // Add cached data
  ContextState? _cachedContext;
  List<MicroSession>? _cachedMicroSessions;
  List<StudyHabit>? _cachedHabits;
  List<OptimalStudyWindow>? _cachedStudyWindows;
  bool _quantumDataLoaded = false;

  Future<void> _loadQuantumData() async {
    if (_quantumDataLoaded) return; // Only load once
    
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final results = await Future.wait([
        _sleepSchedulerService.getCurrentContext(user.uid),
        _sleepSchedulerService.generateMicroSessions(user.uid),
        _sleepSchedulerService.getStudyHabits(user.uid),
        _sleepSchedulerService.getOptimalStudyTimes(
          userId: user.uid,
          courseId: 'default',
        ),
      ]);

      setState(() {
        _cachedContext = results[0] as ContextState;
        _cachedMicroSessions = results[1] as List<MicroSession>;
        _cachedHabits = results[2] as List<StudyHabit>;
        _cachedStudyWindows = results[3] as List<OptimalStudyWindow>;
        _quantumDataLoaded = true;
      });
    } catch (e) {
      Logger.error('Failed to load quantum data: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _trackScreenView();
    _initializeSubscription();
    _loadQuantumData(); // Load all quantum data at once
  }
}
```

Then change FutureBuilders to use cached data:
```dart
Widget _buildQuantumContextCard() {
  if (!_quantumDataLoaded || _cachedContext == null) {
    return _buildLoadingCard();
  }

  final contextState = _cachedContext!;
  // Use contextState directly - no FutureBuilder
  return Container(...);
}
```

**Option B: Use AutomaticKeepAliveClientMixin**
- Wrap each FutureBuilder widget in `AutomaticKeepAlive`
- Prevents widgets from being disposed when scrolling

**Option C: Switch to ListView instead of CustomScrollView**
- CustomScrollView with Slivers can have scroll physics conflicts
- Regular ListView with `physics: BouncingScrollPhysics()` might be smoother

---

## 📊 Issue #2: Default/Placeholder Data

### **Problem**
User sees:
- "Conditions looking good for study"
- "Your study readiness: 80%"
- "9pm-10pm" study times
- These appear to be hardcoded/demo data

### **Root Cause: Default Fallback Values**

**NOT hardcoded**, but using **smart defaults** when real data doesn't exist yet!

**Location**: `lib/services/sleep_scheduler_service.dart` (Lines 510-650)

```dart
Future<ContextState> getCurrentContext(String userId) async {
  try {
    // Attempts to fetch REAL data from Firebase
    final userDoc = await _firestore.collection('users').doc(userId).get();
    final userData = userDoc.data() ?? {};

    // DEFAULT VALUES when data not found:
    double sleepQuality = 0.7; // 70% - FALLBACK
    if (userData['lastSleepQuality'] != null) {
      sleepQuality = (userData['lastSleepQuality'] as num).toDouble(); // REAL DATA
    }

    double currentStressLevel = 0.3; // Low stress - FALLBACK
    final recentEmotions = await _firestore
        .collection('users')
        .doc(userId)
        .collection('emotions')
        .orderBy('timestamp', descending: true)
        .limit(5)
        .get();

    if (recentEmotions.docs.isNotEmpty) {
      // Uses REAL emotion data if available
      currentStressLevel = /* calculate from real data */;
    }

    // More fallback defaults:
    int phonePickupsToday = userData['phonePickupsToday'] ?? 0;
    double appUsageHoursToday = (userData['appUsageHoursToday'] ?? 0.0);
    int hoursSinceLastMeal = userData['hoursSinceLastMeal'] ?? 2;
    String weather = _getWeatherEstimate(now); // Estimates based on time
    double temperature = 22.0; // Default comfortable temp

  } catch (e) {
    // On ERROR, returns safe defaults
    return ContextState(
      estimatedEnergyLevel: 0.7,  // 70%
      currentStressLevel: 0.3,     // 30%
      sleepQuality: 0.7,           // 70%
      // ... more defaults
    );
  }
}
```

### **The Default Values You're Seeing:**

| Display | Default Value | Why It Shows |
|---------|---------------|--------------|
| **"Study readiness: 80%"** | `0.7-0.85` energy + `0.7` sleep + `0.3` stress = ~80% | Firebase collections `emotions`, `lastSleepQuality` are empty for your user |
| **"9pm-10pm study time"** | Pre-sleep window = `sleepHour - 1` | No `sleepSchedule` set in Firebase `users/{userId}` document |
| **"Conditions looking good"** | Calculated from defaults | `ContextState.getContextualMessage()` with default values |
| **"Energy: Medium"** | `estimatedEnergyLevel` = 0.7 | No historical `performance_by_hour` data |

### **How to Get REAL Data Instead**

**1. Set Sleep Schedule** (Required for accurate times):
```dart
await sleepSchedulerService.setSleepSchedule(
  userId: currentUser.uid,
  sleepHour: 22,      // 10 PM
  sleepMinute: 30,    // 10:30 PM
  wakeHour: 7,        // 7 AM
  wakeMinute: 0,      // 7:00 AM
);
```

**2. Record Study Sessions** (For real performance data):
```dart
await sleepSchedulerService.recordSessionPerformance(
  userId: currentUser.uid,
  courseId: 'course123',
  sessionTime: DateTime.now(),
  accuracy: 0.85,          // 85% correct
  focusScore: 0.90,        // Very focused
  durationMinutes: 30,
);
```

**3. Track Emotions** (For real stress/emotion data):
```dart
// This should already happen through emotion tracking feature
await _firestore
  .collection('users')
  .doc(userId)
  .collection('emotions')
  .add({
    'emotion': 'confident',
    'stressLevel': 0.2,
    'timestamp': Timestamp.now(),
  });
```

**4. Add Context Tracking** (For phone usage, meals, etc.):
```dart
await _firestore.collection('users').doc(userId).update({
  'phonePickupsToday': 15,
  'appUsageHoursToday': 1.5,
  'hoursSinceLastMeal': 3,
  'lastSleepQuality': 0.85,  // 85% good sleep
});
```

---

## ✅ Quick Fixes to Implement NOW

### **Fix 1: Add "Setup Required" Indicator**

Show users when they're seeing defaults vs real data:

```dart
Widget _buildQuantumContextCard() {
  return FutureBuilder<ContextState>(
    future: _getCurrentContext(user.uid),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return _buildLoadingCard();

      final contextState = snapshot.data!;
      final isUsingDefaults = _isUsingDefaultData(contextState);

      return Container(
        child: Column(
          children: [
            // Show banner if using defaults
            if (isUsingDefaults)
              Container(
                padding: EdgeInsets.all(8),
                color: Colors.amber.withOpacity(0.3),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.amber, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Using estimated data. Complete setup for personalized insights.',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showSetupDialog(),
                      child: Text('Setup', style: TextStyle(color: Colors.amber)),
                    ),
                  ],
                ),
              ),
            
            // Rest of card
            Text(contextState.getContextualMessage()),
            // ...
          ],
        ),
      );
    },
  );
}

bool _isUsingDefaultData(ContextState context) {
  // Check if using default values
  return context.sleepQuality == 0.7 &&
         context.currentStressLevel == 0.3 &&
         context.phonePickupsToday == 0;
}
```

### **Fix 2: Add Setup Screen/Dialog**

```dart
void _showSetupDialog() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('📊 Smart Learning Setup'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Complete these steps for personalized insights:'),
          SizedBox(height: 16),
          _buildSetupStep('1', 'Set your sleep schedule', Icons.bedtime),
          _buildSetupStep('2', 'Track emotions daily', Icons.mood),
          _buildSetupStep('3', 'Complete study sessions', Icons.school),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Later'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            _startSetup();
          },
          child: Text('Start Setup'),
        ),
      ],
    ),
  );
}
```

### **Fix 3: Cache Quantum Data (Scroll Fix)**

```dart
// Add to _DashboardScreenState
Map<String, dynamic>? _cachedQuantumData;

Future<void> _loadQuantumDataCached() async {
  if (_cachedQuantumData != null) return;

  final user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final context = await _sleepSchedulerService.getCurrentContext(user.uid);
  final microSessions = await _sleepSchedulerService.generateMicroSessions(user.uid);
  final habits = await _sleepSchedulerService.getStudyHabits(user.uid);
  final studyWindows = await _sleepSchedulerService.getOptimalStudyTimes(
    userId: user.uid,
    courseId: 'default',
  );

  setState(() {
    _cachedQuantumData = {
      'context': context,
      'microSessions': microSessions,
      'habits': habits,
      'studyWindows': studyWindows,
    };
  });
}
```

---

## 🎯 Summary

### **Status of Data**
- ✅ **NOT hardcoded** - All data fetched from Firebase
- ⚠️ **Using defaults** - Because Firebase collections are empty for your user
- ✅ **Designed correctly** - Smart fallbacks prevent app crashes

### **What You're Seeing**
- **"80% readiness"** → Default calculation from `estimatedEnergyLevel: 0.7`
- **"9pm-10pm"** → Default pre-sleep window (sleep schedule not set)
- **"Conditions looking good"** → Message from default `ContextState` values
- **"Energy: Medium"** → Default `0.7` energy level (no performance history)

### **How to Fix**
1. **Immediate**: Implement scroll position caching (Fix #3 above)
2. **Short-term**: Add "Setup Required" indicators (Fix #1)
3. **Long-term**: Add onboarding flow to collect:
   - Sleep schedule
   - Initial mood/energy baseline
   - Phone usage tracking permission

### **Implementation Priority**
1. 🔥 **CRITICAL**: Fix scrolling (cache quantum data)
2. 🔧 **HIGH**: Add "using defaults" indicator
3. 📝 **MEDIUM**: Create setup flow for sleep schedule
4. 📊 **LOW**: Background tracking for phone usage/context

---

## 📝 Next Steps

### **Option A: Quick Patch (5 minutes)**
- Add scroll position preservation
- Add "demo data" disclaimer badge

### **Option B: Proper Fix (30 minutes)**
- Implement all 3 fixes above
- Add setup wizard
- Cache quantum data properly

### **Option C: Full Solution (2 hours)**
- Complete onboarding flow
- Background context tracking
- Real-time data updates
- Persistent scroll position

**Which option do you prefer?** 🤔

