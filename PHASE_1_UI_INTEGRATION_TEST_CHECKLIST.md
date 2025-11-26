# Phase 1 UI Integration Test Checklist

## Test Environment Setup

### Prerequisites
- [ ] Flutter app running on device/emulator
- [ ] User logged in with valid Firebase account
- [ ] Internet connection available
- [ ] Fresh install or cleared app data (for clean test)

---

## Test Suite 1: Visual Content Preferences Screen

### Navigation Test
- [ ] **TC-1.1**: Open Settings screen
  - Expected: Settings screen displays with all sections
  
- [ ] **TC-1.2**: Locate "Visual Content Preferences" section
  - Expected: Section visible with 2 tiles

- [ ] **TC-1.3**: Tap "Diagram Preferences" tile
  - Expected: Navigate to Visual Content Preferences Screen
  - Expected: Screen loads in <200ms

### UI Rendering Test
- [ ] **TC-1.4**: Verify screen title
  - Expected: "Visual Content Preferences" in app bar

- [ ] **TC-1.5**: Verify all sections visible
  - Expected: Diagram Style selector
  - Expected: Complexity Level selector
  - Expected: Color Scheme selector
  - Expected: Annotation Density selector
  - Expected: Additional Options section
  - Expected: Save/Reset buttons at bottom

- [ ] **TC-1.6**: Verify default selections
  - Expected: "Colorful" style selected (if first run)
  - Expected: "Moderate" complexity selected
  - Expected: "Standard Colors" scheme selected
  - Expected: "Standard" annotation density selected

### Interaction Test - Diagram Style
- [ ] **TC-1.7**: Tap "Minimal" style option
  - Expected: Card background changes to indicate selection
  - Expected: "Save Preferences" button becomes enabled
  - Expected: Visual feedback (highlight/border)

- [ ] **TC-1.8**: Tap "Detailed" style option
  - Expected: "Minimal" deselects
  - Expected: "Detailed" selects
  - Expected: Single selection enforced

- [ ] **TC-1.9**: Tap "Academic" style option
  - Expected: Style changes to Academic
  
- [ ] **TC-1.10**: Tap "Colorful" style option
  - Expected: Back to original selection

### Interaction Test - Complexity Level
- [ ] **TC-1.11**: Tap "Simple" complexity
  - Expected: Selection changes
  - Expected: Save button remains enabled

- [ ] **TC-1.12**: Tap "Advanced" complexity
  - Expected: Selection changes to Advanced

- [ ] **TC-1.13**: Tap "Moderate" complexity
  - Expected: Back to default

### Interaction Test - Color Scheme
- [ ] **TC-1.14**: Tap "Dark Mode" color scheme
  - Expected: Selection changes
  
- [ ] **TC-1.15**: Tap "Light Mode" color scheme
  - Expected: Selection changes

- [ ] **TC-1.16**: Tap "Colorblind-Friendly" color scheme
  - Expected: Selection changes
  - Expected: Description shows accessibility focus

- [ ] **TC-1.17**: Tap "Standard Colors" color scheme
  - Expected: Back to default

### Interaction Test - Annotation Density
- [ ] **TC-1.18**: Tap "Minimal" annotation density
  - Expected: Selection changes

- [ ] **TC-1.19**: Tap "Comprehensive" annotation density
  - Expected: Selection changes
  - Expected: Description shows "Maximum detail"

- [ ] **TC-1.20**: Tap "Standard" annotation density
  - Expected: Back to default

### Interaction Test - Additional Options
- [ ] **TC-1.21**: Toggle "Auto-generate diagrams" switch
  - Expected: Switch animates ON
  - Expected: Save button enabled

- [ ] **TC-1.22**: Toggle "Enable diagram caching" switch
  - Expected: Switch animates ON/OFF
  - Expected: Warning if disabling (optional)

- [ ] **TC-1.23**: Toggle "Show diagram analytics" switch
  - Expected: Switch animates ON/OFF

### Save Functionality Test
- [ ] **TC-1.24**: Make multiple changes
  - Action: Select "Detailed" style
  - Action: Select "Advanced" complexity
  - Action: Select "Dark Mode" colors
  - Action: Toggle "Auto-generate" ON
  - Expected: All changes reflected in UI

- [ ] **TC-1.25**: Tap "Save Preferences" button
  - Expected: Loading indicator appears briefly
  - Expected: Success SnackBar: "Preferences saved successfully!"
  - Expected: Button returns to disabled state

- [ ] **TC-1.26**: Close and reopen screen
  - Expected: All saved preferences still selected
  - Expected: Data persisted correctly

### Reset Functionality Test
- [ ] **TC-1.27**: Make changes (don't save)
  - Action: Select different style
  - Action: Select different complexity
  - Expected: Changes visible

- [ ] **TC-1.28**: Tap "Reset to Defaults" button
  - Expected: Confirmation dialog appears
  - Expected: Title: "Reset Preferences?"
  - Expected: Message about defaults
  - Expected: Cancel and Confirm buttons

- [ ] **TC-1.29**: Tap "Cancel" in dialog
  - Expected: Dialog closes
  - Expected: Changes remain

- [ ] **TC-1.30**: Tap "Reset to Defaults" again
  - Action: Tap "Confirm"
  - Expected: All selections reset to defaults
  - Expected: Success SnackBar: "Preferences reset to defaults"

### Error Handling Test
- [ ] **TC-1.31**: Disconnect internet
  - Action: Make changes
  - Action: Tap Save
  - Expected: Error SnackBar (Firestore sync may fail)
  - Expected: Local Hive save still works

- [ ] **TC-1.32**: Reconnect internet
  - Action: Tap Save again
  - Expected: Sync to Firestore succeeds

---

## Test Suite 2: Cache Management Screen

### Navigation Test
- [ ] **TC-2.1**: From Settings, tap "Cache Management" tile
  - Expected: Navigate to Cache Management Screen
  - Expected: Screen loads with statistics

### UI Rendering Test - Overview Card
- [ ] **TC-2.2**: Verify "Cache Overview" card displays
  - Expected: Title with storage icon
  - Expected: 4 statistics rows visible

- [ ] **TC-2.3**: Verify statistics accuracy
  - Expected: "Total Diagrams" shows number ≥ 0
  - Expected: "Storage Used" shows formatted size (B/KB/MB/GB)
  - Expected: "Avg Usage" shows decimal number with "x"
  - Expected: "Cache Hit Rate" shows percentage

### UI Rendering Test - Coverage Card
- [ ] **TC-2.4**: Verify "Coverage" card displays
  - Expected: Title with analytics icon
  - Expected: "Subjects Covered" count
  - Expected: "Topics Covered" count

### UI Rendering Test - Performance Card
- [ ] **TC-2.5**: Verify "Performance" card displays
  - Expected: Title with speed icon
  - Expected: 3 benefit rows:
    - ⚡ Instant Loading
    - 💰 Cost Savings
    - 📱 Offline Access

### UI Rendering Test - Actions Card
- [ ] **TC-2.6**: Verify "Cache Actions" card displays
  - Expected: "Clean Unused Diagrams" button
  - Expected: "Refresh Statistics" button
  - Expected: Both buttons full-width

### Refresh Functionality Test
- [ ] **TC-2.7**: Tap "Refresh Statistics" button
  - Expected: Loading indicator appears
  - Expected: Statistics update
  - Expected: New values displayed

- [ ] **TC-2.8**: Tap refresh icon in app bar
  - Expected: Same behavior as button
  - Expected: Statistics reload

### Clean Cache Functionality Test
- [ ] **TC-2.9**: Tap "Clean Unused Diagrams" button
  - Expected: Confirmation dialog appears
  - Expected: Title: "Clean Cache"
  - Expected: Message about LRU cleanup
  - Expected: Cancel and Clean buttons

- [ ] **TC-2.10**: Tap "Cancel" in dialog
  - Expected: Dialog closes
  - Expected: No changes to cache

- [ ] **TC-2.11**: Tap "Clean Unused Diagrams" again
  - Action: Tap "Clean" in dialog
  - Expected: Loading indicator
  - Expected: Success SnackBar: "Cache cleaned successfully!"
  - Expected: Statistics auto-refresh
  - Expected: "Total Diagrams" count decreases (if unused diagrams existed)
  - Expected: "Storage Used" decreases

- [ ] **TC-2.12**: Tap clean icon in app bar
  - Expected: Same behavior as button

### Statistics Format Test
- [ ] **TC-2.13**: Verify storage size formatting
  - If <1KB: Shows "X B"
  - If <1MB: Shows "X.X KB"
  - If <1GB: Shows "X.X MB"
  - If ≥1GB: Shows "X.X GB"

- [ ] **TC-2.14**: Verify percentage formatting
  - Hit Rate: Shows "XX.X%"
  - Properly formatted with 1 decimal place

### Empty State Test
- [ ] **TC-2.15**: Clear all cache (via clean until 0)
  - Expected: "Total Diagrams: 0"
  - Expected: "Storage Used: 0 B"
  - Expected: Screen still renders correctly

### Error Handling Test
- [ ] **TC-2.16**: Disconnect internet
  - Action: Tap Refresh
  - Expected: Statistics still load from local Hive
  
- [ ] **TC-2.17**: Force service error (dev mode)
  - Expected: Error SnackBar displays
  - Expected: App doesn't crash

---

## Test Suite 3: Settings Screen Integration

### Section Display Test
- [ ] **TC-3.1**: Open Settings screen
  - Expected: "Visual Content Preferences" section visible
  - Expected: Section positioned logically (suggest after "Study Preferences")

- [ ] **TC-3.2**: Verify section tiles
  - Expected: 2 tiles in section:
    1. "Diagram Preferences" with appropriate icon
    2. "Cache Management" with appropriate icon
  - Expected: Both tiles tappable

### Navigation Flow Test
- [ ] **TC-3.3**: Navigate Settings → Diagram Preferences → Back
  - Expected: Smooth navigation
  - Expected: Back button returns to Settings

- [ ] **TC-3.4**: Navigate Settings → Cache Management → Back
  - Expected: Smooth navigation
  - Expected: Back button returns to Settings

- [ ] **TC-3.5**: Deep navigation test
  - Action: Settings → Diagram Preferences → Save
  - Action: Back to Settings
  - Action: Cache Management
  - Expected: All navigation works
  - Expected: No navigation stack issues

### Auth Gate Test
- [ ] **TC-3.6**: Log out of app
  - Action: Tap "Diagram Preferences" tile
  - Expected: Error SnackBar: "Please sign in to access visual content preferences"
  - Expected: No navigation occurs

- [ ] **TC-3.7**: Still logged out
  - Action: Tap "Cache Management" tile
  - Expected: Error SnackBar: "Please sign in to access cache management"
  - Expected: No navigation occurs

- [ ] **TC-3.8**: Log back in
  - Action: Tap either tile
  - Expected: Navigation works normally

---

## Test Suite 4: End-to-End Integration

### Preference → Cache Flow
- [ ] **TC-4.1**: Start fresh (clear cache)
  - Action: Open Cache Management
  - Expected: 0 diagrams cached

- [ ] **TC-4.2**: Set preferences
  - Action: Open Diagram Preferences
  - Action: Select "Detailed" style
  - Action: Select "Advanced" complexity
  - Action: Enable "Auto-generate diagrams"
  - Action: Save

- [ ] **TC-4.3**: Generate some diagrams
  - Action: Navigate to a topic
  - Action: View diagram (auto-generated with new preferences)
  - Expected: Diagram generated with "Detailed + Advanced" style

- [ ] **TC-4.4**: Check cache
  - Action: Open Cache Management
  - Expected: "Total Diagrams: 1" (or more)
  - Expected: Storage size > 0

- [ ] **TC-4.5**: Generate more diagrams
  - Action: Navigate to 5 different topics
  - Action: View diagrams
  - Expected: All auto-generated

- [ ] **TC-4.6**: Verify cache growth
  - Action: Open Cache Management
  - Expected: "Total Diagrams: 6" (or actual count)
  - Expected: Storage increased

- [ ] **TC-4.7**: Clean cache
  - Action: Clean unused diagrams
  - Expected: Recently used diagrams retained
  - Expected: Old diagrams removed

### Offline Mode Test
- [ ] **TC-4.8**: With cached diagrams, disconnect internet
  - Action: Navigate to previously cached topic
  - Expected: Diagram loads instantly from cache
  - Expected: Cache hit rate increases

- [ ] **TC-4.9**: Check statistics offline
  - Action: Open Cache Management
  - Expected: Statistics load from local Hive
  - Expected: All data visible

- [ ] **TC-4.10**: Try to save preferences offline
  - Action: Open Diagram Preferences
  - Action: Change settings
  - Action: Save
  - Expected: Local Hive save succeeds
  - Expected: Firestore sync queued (sync when online)

### Performance Test
- [ ] **TC-4.11**: Cache hit performance
  - Action: View 10 previously cached diagrams
  - Expected: Each loads in <100ms
  - Expected: No network requests

- [ ] **TC-4.12**: Cache miss performance
  - Action: View new diagram (not cached)
  - Expected: API generation occurs
  - Expected: Result cached automatically
  - Expected: Second view instant

### Data Consistency Test
- [ ] **TC-4.13**: Multi-device sync
  - Device A: Change preferences
  - Device A: Save
  - Device B: Open preferences screen
  - Expected: Changes synced via Firestore

- [ ] **TC-4.14**: Cache independence
  - Device A: Cache 20 diagrams
  - Device B: Check cache
  - Expected: Each device has independent cache
  - Expected: Statistics different per device

---

## Test Suite 5: Edge Cases & Stress Tests

### Large Cache Test
- [ ] **TC-5.1**: Generate 100+ diagrams
  - Expected: Cache statistics accurate
  - Expected: Storage size correctly calculated
  - Expected: No performance degradation

- [ ] **TC-5.2**: Clean large cache
  - Action: Trigger cleanup
  - Expected: LRU algorithm works
  - Expected: Least-used diagrams removed
  - Expected: Completion time reasonable (<5s)

### Rapid Interaction Test
- [ ] **TC-5.3**: Rapidly change preferences
  - Action: Quickly tap different options
  - Expected: UI remains responsive
  - Expected: Last selection applies

- [ ] **TC-5.4**: Spam save button
  - Action: Tap Save repeatedly
  - Expected: Only one save operation
  - Expected: Button disabled during save

- [ ] **TC-5.5**: Rapid navigation
  - Action: Settings → Preferences → Back → Preferences → Back
  - Expected: No crashes
  - Expected: Clean navigation stack

### Memory Pressure Test
- [ ] **TC-5.6**: Low memory scenario
  - Action: Open preferences screen
  - Expected: Screen renders
  - Expected: No out-of-memory errors

- [ ] **TC-5.7**: Background/Foreground cycle
  - Action: Open preferences, make changes
  - Action: Background app (home button)
  - Action: Foreground app
  - Expected: Changes preserved
  - Expected: No state loss

### Rotation Test (Mobile)
- [ ] **TC-5.8**: Rotate device on preferences screen
  - Expected: UI adapts to landscape
  - Expected: All selections preserved
  - Expected: No layout issues

- [ ] **TC-5.9**: Rotate on cache management screen
  - Expected: Statistics still visible
  - Expected: Layout responsive

---

## Test Suite 6: Accessibility & UX

### Screen Reader Test
- [ ] **TC-6.1**: Enable TalkBack/VoiceOver
  - Action: Navigate preferences screen
  - Expected: All options readable
  - Expected: Descriptions announced

- [ ] **TC-6.2**: Select options with screen reader
  - Expected: Selection feedback announced
  - Expected: State changes clear

### Large Text Test
- [ ] **TC-6.3**: Enable large text (system settings)
  - Action: Open preferences screen
  - Expected: Text scales appropriately
  - Expected: No overflow issues

- [ ] **TC-6.4**: Enable largest text size
  - Expected: UI still usable
  - Expected: Buttons accessible

### Dark Mode Test
- [ ] **TC-6.5**: Enable system dark mode
  - Expected: Glassmorphic design adapts
  - Expected: Good contrast maintained
  - Expected: All text readable

### Color Contrast Test
- [ ] **TC-6.6**: Verify contrast ratios
  - Expected: Text on glass cards readable
  - Expected: Selected vs unselected clear
  - Expected: WCAG AA compliance

---

## Bug Report Template

If any test fails, use this template:

```markdown
### Bug Report: [TC-X.X - Test Name]

**Severity**: [Critical/High/Medium/Low]

**Steps to Reproduce**:
1. 
2. 
3. 

**Expected Behavior**:
- 

**Actual Behavior**:
- 

**Screenshots/Videos**:
[Attach if applicable]

**Device Info**:
- Device: 
- OS Version: 
- App Version: 
- Flutter Version: 

**Additional Context**:
- 
```

---

## Test Summary Report Template

After completing all tests:

```markdown
## Phase 1 UI Integration Test Summary

**Test Date**: YYYY-MM-DD
**Tester**: [Name]
**Environment**: [Device/Emulator + OS]

### Results
- Total Test Cases: 109
- Passed: XX
- Failed: XX
- Skipped: XX
- Pass Rate: XX%

### Critical Issues
[List any critical bugs found]

### High Priority Issues
[List any high priority bugs found]

### Medium/Low Priority Issues
[List any medium/low bugs found]

### Recommendations
[Any recommendations for improvements]

### Sign-Off
- [ ] All critical issues resolved
- [ ] Phase 1 UI approved for production
- [ ] Ready to proceed to Phase 2

**Tester Signature**: _______________
**Date**: _______________
```

---

## Quick Smoke Test (5 minutes)

For rapid verification after code changes:

1. [ ] Open Settings
2. [ ] Tap "Diagram Preferences"
3. [ ] Change any preference
4. [ ] Save
5. [ ] Back to Settings
6. [ ] Tap "Cache Management"
7. [ ] View statistics
8. [ ] Clean cache
9. [ ] No crashes
10. [ ] No errors

**Pass/Fail**: _______________

---

**Document Version**: 1.0  
**Last Updated**: 2025-01-XX  
**Next Review**: After Phase 2 completion
