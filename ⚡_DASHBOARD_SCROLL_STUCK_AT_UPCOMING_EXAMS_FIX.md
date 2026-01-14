# ⚡ Dashboard Scroll Stuck at Upcoming Exams Container - Troubleshooting

**Status:** 🔧 IN PROGRESS  
**Date:** January 14, 2026  
**Issue:** Scroll gets stuck at the "upcoming exams container" level when trying to scroll back up

---

## Problem Description

**User Report:**
> "when i scroll down the dashboard screen and want to scroll back up it does not, it gets stuck half way no matter how much i try. this happens at the level of the upcoming exams container"

**Specific Behavior:**
- Can scroll DOWN past the upcoming exams container ✓
- CANNOT scroll back UP when at or past that position ✗
- Gets stuck at the upcoming exams container level specifically

---

## Attempted Fixes

### Fix #1: Added BouncingScrollPhysics to Both CustomScrollViews ✅
**Commit:** `b81c738`  
**What:** Added `BouncingScrollPhysics` with `AlwaysScrollableScrollPhysics` parent to both CustomScrollView instances

**Result:** Did not fully resolve the issue - scroll still gets stuck at upcoming exams level

### Fix #2: Added Explicit ScrollController ⏳
**Commit:** `a38dc4b`  
**What:** Added explicit ScrollController to manage scroll behavior

```dart
// Added to state
final ScrollController _scrollController = ScrollController();

// Added to CustomScrollView
CustomScrollView(
  controller: _scrollController,
  physics: const BouncingScrollPhysics(
    parent: AlwaysScrollableScrollPhysics(),
  ),
  ...
)

// Properly disposed
@override
void dispose() {
  _scrollController.dispose();
  ...
}
```

**Status:** TESTING REQUIRED

---

## Technical Analysis

### Dashboard Structure

```
CustomScrollView (line 237) with BouncingScrollPhysics ✓
├── SliverAppBar (expandedHeight: 120, pinned: true)
├── SliverToBoxAdapter (ViewOnlyModeBanner)
└── SliverList with SliverChildListDelegate
    ├── DailyGoalsWidget
    ├── ContinueStudyingWidget
    ├── Quantum Context Card
    ├── Micro Sessions Row
    ├── Habit Tracker Card
    ├── StreakFreezeWidget
    ├── LeagueStandingsWidget
    ├── 🔴 UpcomingExamsCard ← STUCK HERE
    ├── GamificationDashboard
    ├── Optimal Study Times
    └── ... more widgets
```

### Widget Hierarchy at Problem Area

**Line 400-410 in dashboard_screen.dart:**
```dart
// === LEAGUE STANDINGS (before problem area) ===
Container(
  key: const ValueKey('league_standings_container'),
  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  child: const LeagueStandingsWidget(...),
),

// === 🔴 UPCOMING EXAMS (where scroll gets stuck) ===
Container(
  key: const ValueKey('upcoming_exams_container'),
  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  child: const UpcomingExamsCard(...), ← PROBLEM POINT
),

// === GAMIFICATION (after problem area) ===
Container(
  key: const ValueKey('gamification_container'),
  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  child: const GamificationDashboard(...),
),
```

---

## Possible Root Causes

### 1. ⚠️ SliverList with SliverChildListDelegate
**Issue:** Using `SliverChildListDelegate` loads ALL children at once
- Can cause performance issues with many widgets
- May cause scroll position calculation problems
- Better to use `SliverChildBuilderDelegate` for lazy loading

### 2. ⚠️ Widget Height Calculation Issues
**Issue:** UpcomingExamsCard might be reporting incorrect height
- Flutter might think the scrollable area ends there
- Check if card has unbounded height constraints

### 3. ⚠️ Nested Touch/Gesture Conflicts
**Issue:** Widget might be consuming touch gestures
- Check for GestureDetectors in UpcomingExamsCard
- Check for conflicting gesture recognizers

### 4. ⚠️ Content Size vs. Viewport
**Issue:** Accumulated widget heights might exceed safe boundaries
- SliverAppBar (120px expandable)
- Multiple widgets before upcoming exams
- Might hit a render boundary at this point

---

## Additional Diagnostic Checks

### Check #1: Verify UpcomingExamsCard Doesn't Have Nested Scrollables
```bash
grep -n "ListView\|SingleChildScrollView\|ScrollView" lib/widgets/dashboard/upcoming_exams_card.dart
```
**Result:** ✅ No nested scrollables found

### Check #2: Verify No GestureDetectors Blocking Scroll
```bash
grep -n "GestureDetector\|InkWell\|onPan\|onDrag" lib/widgets/dashboard/upcoming_exams_card.dart
```
**Status:** Needs verification

### Check #3: Check Widget Before Problem Area
```bash
grep -n "ListView\|SingleChildScrollView\|ScrollView" lib/widgets/dashboard/league_standings_widget.dart
```
**Result:** ✅ No problematic scrollables found

---

## Testing Instructions

### Test #1: Basic Scroll Test
1. Hot restart app on device
2. Navigate to Dashboard
3. Scroll down past the "Upcoming Exams" card
4. Try to scroll back up
5. **Expected:** Should scroll smoothly to top
6. **Actual:** Report if still gets stuck

### Test #2: Identify Exact Stuck Position
1. Scroll down slowly
2. Note exactly where scroll stops working
3. Take screenshot if possible
4. Report which widget is visible at stuck position

### Test #3: Scroll Physics Verification
1. Try fast flick scroll down
2. Try fast flick scroll up
3. Try slow drag scroll up
4. Report which method (if any) works

---

## Next Steps if Issue Persists

### Option A: Replace SliverChildListDelegate with SliverChildBuilderDelegate

**Change from:**
```dart
SliverList(
  delegate: SliverChildListDelegate([
    widget1,
    widget2,
    ...
  ]),
)
```

**To:**
```dart
SliverList(
  delegate: SliverChildBuilderDelegate(
    (context, index) {
      switch (index) {
        case 0: return widget1;
        case 1: return widget2;
        ...
      }
    },
    childCount: totalWidgets,
  ),
)
```

**Why:** Better performance and scroll calculation with lazy loading

### Option B: Add Key to Each Container

**Ensure each widget has a unique GlobalKey:**
```dart
final _upcomingExamsKey = GlobalKey();

Container(
  key: _upcomingExamsKey,
  child: const UpcomingExamsCard(),
)
```

**Why:** Helps Flutter maintain widget identity during rebuilds

### Option C: Wrap Problem Area in RepaintBoundary

```dart
RepaintBoundary(
  child: Container(
    key: const ValueKey('upcoming_exams_container'),
    child: const UpcomingExamsCard(),
  ),
)
```

**Why:** Isolates repaint area, prevents parent rebuilds affecting scroll

### Option D: Check for FutureBuilder Issues

The UpcomingExamsCard uses `Consumer2<ExamProvider, TimetableProvider>`. If these providers are rebuilding frequently:

```dart
// Add to see if rebuilds are the issue
@override
Widget build(BuildContext context) {
  print('🔄 UpcomingExamsCard rebuild at ${DateTime.now()}');
  return Consumer2<ExamProvider, TimetableProvider>(
    ...
  );
}
```

---

## Debug Logging to Add

### In dashboard_screen.dart:

```dart
final ScrollController _scrollController = ScrollController();

@override
void initState() {
  super.initState();
  _scrollController.addListener(() {
    print('📍 Scroll position: ${_scrollController.position.pixels}');
    print('📍 Max scroll: ${_scrollController.position.maxScrollExtent}');
    print('📍 Can scroll up: ${_scrollController.position.pixels > 0}');
  });
}
```

**What to look for:**
- Does scroll position change when trying to scroll up?
- Is maxScrollExtent calculation correct?
- Are there sudden jumps in position?

---

## Related Files

- `lib/screens/dashboard/dashboard_screen.dart` - Main dashboard (lines 400-410 problem area)
- `lib/widgets/dashboard/upcoming_exams_card.dart` - The problematic widget
- `lib/widgets/dashboard/league_standings_widget.dart` - Widget before problem area
- `⚡_DASHBOARD_SCROLL_FIX_COMPLETE.md` - Previous fix documentation

---

## Commit History

1. **8508824** - Major feature deployment
2. **2ea286b** - First scroll fix (first CustomScrollView)
3. **389b0bc** - Flashcard cleanup
4. **b81c738** - Complete scroll fix (second CustomScrollView)
5. **a38dc4b** - Added ScrollController for better control ⬅️ **Current**

---

## Questions for User

1. **Does the scroll work if you try scrolling UP from BELOW the upcoming exams card?**
   - If YES: Issue is specific to that widget position
   - If NO: Issue is more general

2. **Can you scroll horizontally at all when stuck?**
   - Might indicate gesture conflict

3. **Does tapping on a different part of the screen "unlock" the scroll?**
   - Might indicate focus/touch issues

4. **Is this on the FIRST tab/view or SECOND tab/view of dashboard?**
   - Remember: Dashboard has two CustomScrollView instances

---

**Current Status:** Waiting for user to test commit `a38dc4b` with ScrollController
