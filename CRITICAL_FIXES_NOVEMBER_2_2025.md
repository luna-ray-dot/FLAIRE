# CRITICAL FIXES - November 2, 2025

## Priority 1: setState() During Build Errors

### Issue
Multiple providers and screens calling `setState()` or `notifyListeners()` during the build phase, causing framework exceptions.

**Affected Components:**
- StudyProvider (line 198)
- Multiple screens calling methods in initState that trigger setState

**Stack Trace:**
```
setState() or markNeedsBuild() called during build.
The widget on which setState() or markNeedsBuild() was called was:
  _InheritedProviderScope<StudyProvider?>
```

### Solution
Use `WidgetsBinding.instance.addPostFrameCallback()` or `SchedulerBinding.instance.addPostFrameCallback()` to defer state changes until after the build phase completes.

---

## Priority 2: Massive Firestore Permission Denied Errors

### Collections with PERMISSION_DENIED:
1. `subscriptions` - Trial eligibility check failing
2. `users` - Write operations failing  
3. `analytics_events` - Logging failing
4. `tutoring_sessions` - AI tutor history failing
5. `learning_paths` - Featured/enrolled paths failing
6. `user_progress` - Progress tracking failing
7. `user_achievements` - Achievement system failing
8. `study_plans` - Active plans failing
9. `interventions` - CEAT interventions failing
10. `motivation_profiles` - Motivation system failing
11. `emotion_history` - Emotion tracking failing
12. `friends` - Social features failing
13. `battles` - PvP battles failing
14. `tournaments` - Tournament system failing
15. `study_buddy_relationships` - Study buddies failing
16. `collaborative_notes` - Collaboration failing
17. `study_rooms` - Virtual study rooms failing
18. `audio_flashcards` - Audio learning failing
19. `ai_tutor_conversations` - AI chat history failing
20. `practice_sessions` - Practice mode failing
21. `study_materials` - Content management failing
22. `insight_schedules` - Automated insights failing

---

## Priority 3: Missing Firestore Composite Indexes

### Queries Requiring Indexes:
1. `subjects` where userId order by createdAt
2. `study_sessions` where userId order by startTime
3. `study_sessions` where userId and createdAt > X order by -createdAt
4. `flashcard_reviews` where userId and timestamp range order by timestamp
5. `study_sessions` where userId and startTime range order by startTime
6. `notifications` where userId order by -createdAt

**Error Message:**
```
The query requires an index. You can create it here: https://console.firebase.google.com/...
```

---

## Priority 4: Missing Provider Registrations

### Providers Not Found:
1. `LearningPathsProvider` - Used in learning paths screen
2. `GamificationProvider` - Used in gamification widgets (4 instances)

**Error:**
```
Error: Could not find the correct Provider<LearningPathsProvider> above this Consumer<LearningPathsProvider> Widget
Error: Could not find the correct Provider<GamificationProvider> above this Consumer<GamificationProvider> Widget
```

---

## Priority 5: ScaffoldMessenger Called Before Build Complete

### Affected Screens:
1. `PracticeSessionScreen` - Calling ScaffoldMessenger.of() in initState (line 71)
2. `OfflineStudyScreenState` - Calling _showErrorSnackBar in initState (line 62)

**Error:**
```
dependOnInheritedWidgetOfExactType<_ScaffoldMessengerScope>() or dependOnInheritedElement() was called before initState() completed.
```

### Solution
Move ScaffoldMessenger calls to `didChangeDependencies()` or use `addPostFrameCallback()`.

---

## Priority 6: setState() After Dispose

### Affected Screen:
`DataManagementScreen` - Calling setState after widget disposed (line 120)

**Error:**
```
setState() called after dispose(): _DataManagementScreenState#94410(lifecycle state: defunct, not mounted)
```

### Solution
Check `mounted` property before calling setState in async operations.

---

## Priority 7: Type Errors

### Type Mismatches:
1. `type 'String' is not a subtype of type 'int' of 'index'` - Array indexing issue
2. `type 'Null' is not a subtype of type 'Subject'` - Missing null check
3. `type 'Null' is not a subtype of type 'Group'` - Missing null check
4. `LateInitializationError: Field '_session@3146494244' has not been initialized` - Late variable not initialized

---

## Priority 8: RenderFlex Overflow

### Overflow Issues:
- 24 pixels on the bottom (multiple instances)
- 17 pixels on the right (multiple instances)

### Solution
Use `Expanded`, `Flexible`, or `SingleChildScrollView` to prevent overflow.

---

## Priority 9: Hard-Coded Data

### Issue from Logs:
```
REMOVE HARD CODED EXAM RESULTS AND AUTOMATED INSIGHT
```

Need to remove any hard-coded test data from production code.

---

## Priority 10: Resource Leaks

### Warnings:
```
W/System: A resource failed to call close.
```

Multiple resources not being properly disposed. Need to ensure all Stream subscriptions, controllers, and resources are disposed in `dispose()` methods.

---

## Implementation Order

1. ✅ Fix Firestore security rules (HIGHEST PRIORITY - blocking all data access)
2. ✅ Fix setState during build issues in providers
3. ✅ Register missing providers
4. ✅ Fix ScaffoldMessenger calls in initState
5. ✅ Fix setState after dispose
6. ✅ Add null checks for type errors
7. ✅ Fix UI overflow issues
8. ✅ Remove hard-coded data
9. ✅ Fix resource leaks
10. ✅ Deploy Firestore indexes

---

## Testing Checklist

- [ ] All Firestore operations complete without permission errors
- [ ] No setState during build errors
- [ ] All providers accessible
- [ ] No ScaffoldMessenger errors
- [ ] No setState after dispose errors
- [ ] No type casting errors
- [ ] No UI overflow errors
- [ ] All resources properly disposed
- [ ] Firestore indexes deployed and working

---

**Status**: IN PROGRESS
**Priority**: CRITICAL
**Estimated Fix Time**: 30-45 minutes
