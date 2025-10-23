# Spacing Consistency Migration Guide

## Overview
This guide helps migrate all hardcoded spacing values to use the `FlaireSpacing` design system tokens.

## 📏 FlaireSpacing Scale
```dart
FlaireSpacing.xs    = 4.0   // Extra small
FlaireSpacing.sm    = 8.0   // Small
FlaireSpacing.md    = 16.0  // Medium (base)
FlaireSpacing.lg    = 24.0  // Large
FlaireSpacing.xl    = 32.0  // Extra large
FlaireSpacing.xxl   = 48.0  // 2X Extra large
FlaireSpacing.xxxl  = 64.0  // 3X Extra large
```

## 🔄 Quick Reference Conversion Table

| Old Value | New Token | Use Case |
|-----------|-----------|----------|
| `4` | `FlaireSpacing.xs` | Tiny gaps, dense lists |
| `8` | `FlaireSpacing.sm` | Icon padding, small spacing |
| `12` | `FlaireSpacing.sm * 1.5` or `12.0` | Between sm and md |
| `16` | `FlaireSpacing.md` | Default padding/margin |
| `20` | `FlaireSpacing.md + FlaireSpacing.xs` | Between md and lg |
| `24` | `FlaireSpacing.lg` | Section spacing |
| `32` | `FlaireSpacing.xl` | Large sections |
| `48` | `FlaireSpacing.xxl` | Major sections |
| `64` | `FlaireSpacing.xxxl` | Hero sections |

## 🎯 Migration Patterns

### Pattern 1: Simple All Padding
**Before:**
```dart
padding: const EdgeInsets.all(16.0)
```
**After:**
```dart
padding: EdgeInsets.all(FlaireSpacing.md)
```

### Pattern 2: Symmetric Padding
**Before:**
```dart
padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
```
**After:**
```dart
padding: EdgeInsets.symmetric(
  horizontal: FlaireSpacing.lg,
  vertical: FlaireSpacing.sm * 1.5, // or use 12.0 for edge cases
)
```

### Pattern 3: Specific Sides
**Before:**
```dart
padding: const EdgeInsets.only(left: 16, right: 16, bottom: 24)
```
**After:**
```dart
padding: EdgeInsets.only(
  left: FlaireSpacing.md,
  right: FlaireSpacing.md,
  bottom: FlaireSpacing.lg,
)
```

### Pattern 4: SizedBox Spacing
**Before:**
```dart
const SizedBox(height: 16)
const SizedBox(width: 24)
```
**After:**
```dart
spaceMd  // Vertical spacing (height: FlaireSpacing.md)
hSpaceLg // Horizontal spacing (width: FlaireSpacing.lg)

// Or use the extension:
FlaireSpacing.md.verticalSpace
FlaireSpacing.lg.horizontalSpace
```

## 📁 Files to Update

### Priority 1: Theme Files (Affects All Components)
- [x] `/lib/theme/flaire_design_system.dart` - Already uses tokens
- [x] `/lib/theme/flaire_design_helpers.dart` - Already uses tokens
- [ ] `/lib/config/theme.dart` - 7 instances found

### Priority 2: Core Widget Files
- [ ] `/lib/utils/accessibility_helpers.dart` - 1 instance
- [ ] `/lib/widgets/navigation/improved_navigation.dart` - 2 instances
- [ ] `/lib/widgets/ui/error_widget.dart` - 1 instance
- [ ] `/lib/widgets/ui/glass_card.dart` - 3 instances
- [ ] `/lib/widgets/ui/glassmorphic_container.dart` - 4 instances
- [ ] `/lib/widgets/achievement_notification_widget.dart` - 2 instances
- [ ] `/lib/widgets/offline_sync_indicator.dart` - 3 instances

### Priority 3: Screen Files
Run search to find all instances:
```bash
grep -r "EdgeInsets\.(all|symmetric|only)([^)]*[0-9]+" lib/screens/ --include="*.dart"
```

## 🔧 Automated Updates

### Step 1: Update Theme File
File: `/lib/config/theme.dart`

**Current Issues:**
```dart
// Line 102
padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
// Should be:
padding: EdgeInsets.symmetric(horizontal: FlaireSpacing.lg, vertical: 12.0)

// Line 116
padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
// Should be:
padding: EdgeInsets.symmetric(horizontal: FlaireSpacing.lg, vertical: 12.0)

// Line 129
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
// Should be:
padding: EdgeInsets.symmetric(
  horizontal: FlaireSpacing.md,
  vertical: FlaireSpacing.sm,
)

// Line 156
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
// Should be:
padding: EdgeInsets.symmetric(horizontal: FlaireSpacing.md, vertical: 12.0)

// Line 220
padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
// Should be:
padding: EdgeInsets.symmetric(horizontal: FlaireSpacing.lg, vertical: 12.0)

// Line 234
padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
// Should be:
padding: EdgeInsets.symmetric(horizontal: FlaireSpacing.lg, vertical: 12.0)

// Line 264
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
// Should be:
padding: EdgeInsets.symmetric(horizontal: FlaireSpacing.md, vertical: 12.0)
```

### Step 2: Update Widget Files

**File: `/lib/widgets/navigation/improved_navigation.dart`**
```dart
// Line 163
padding: const EdgeInsets.symmetric(vertical: 8)
// Should be:
padding: EdgeInsets.symmetric(vertical: FlaireSpacing.sm)

// Line 190
padding: const EdgeInsets.all(4)
// Should be:
padding: EdgeInsets.all(FlaireSpacing.xs)
```

**File: `/lib/widgets/ui/error_widget.dart`**
```dart
// Line 14
padding: const EdgeInsets.all(16.0)
// Should be:
padding: EdgeInsets.all(FlaireSpacing.md)
```

**File: `/lib/widgets/achievement_notification_widget.dart`**
```dart
// Line 102-103
margin: const EdgeInsets.all(16)
padding: const EdgeInsets.all(16)
// Should be:
margin: EdgeInsets.all(FlaireSpacing.md)
padding: EdgeInsets.all(FlaireSpacing.md)
```

**File: `/lib/widgets/offline_sync_indicator.dart`**
```dart
// Line 107
padding: const EdgeInsets.all(24)
// Should be:
padding: EdgeInsets.all(FlaireSpacing.lg)

// Line 165
padding: const EdgeInsets.only(bottom: 12)
// Should be:
padding: EdgeInsets.only(bottom: 12.0) // Keep as-is, between sm and md

// Line 212
padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
// Should be:
padding: EdgeInsets.symmetric(
  horizontal: 12.0,
  vertical: FlaireSpacing.sm,
)
```

**File: `/lib/widgets/ui/glass_card.dart`**
```dart
// Line 138
padding ?? const EdgeInsets.symmetric(horizontal: 32, vertical: 16)
// Should be:
padding ?? EdgeInsets.symmetric(
  horizontal: FlaireSpacing.xl,
  vertical: FlaireSpacing.md,
)

// Line 178
padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
// Should be:
padding ?? EdgeInsets.symmetric(
  horizontal: FlaireSpacing.lg,
  vertical: 12.0,
)

// Line 222
padding: padding ?? const EdgeInsets.all(24)
// Should be:
padding: padding ?? EdgeInsets.all(FlaireSpacing.lg)
```

**File: `/lib/widgets/ui/glassmorphic_container.dart`**
```dart
// Line 126, 146
padding: padding ?? const EdgeInsets.all(16.0)
this.padding = const EdgeInsets.all(16.0)
// Should be:
padding: padding ?? EdgeInsets.all(FlaireSpacing.md)
this.padding = EdgeInsets.all(FlaireSpacing.md)

// Line 226
margin: const EdgeInsets.only(bottom: 20)
// Should be:
margin: EdgeInsets.only(bottom: FlaireSpacing.md + FlaireSpacing.xs)

// Line 294
padding: const EdgeInsets.all(24.0)
// Should be:
padding: EdgeInsets.all(FlaireSpacing.lg)
```

## ✅ Testing After Migration

### Visual Regression Testing
1. Compare screenshots before/after
2. Check all screens for visual consistency
3. Verify no layout breaks

### Spacing Validation
```dart
// Use this helper to validate spacing
assert(
  padding.left % 4 == 0,
  'All spacing should be multiples of 4',
);
```

### Common Issues
- **Cards too cramped**: Increase from `sm` to `md`
- **Too much whitespace**: Decrease from `lg` to `md`
- **Buttons misaligned**: Check vertical/horizontal padding match

## 📊 Progress Tracker

### Theme Files
- [ ] `/lib/config/theme.dart` - 7 instances

### Widget Files
- [ ] `/lib/utils/accessibility_helpers.dart` - 1 instance
- [ ] `/lib/widgets/navigation/improved_navigation.dart` - 2 instances
- [ ] `/lib/widgets/ui/error_widget.dart` - 1 instance
- [ ] `/lib/widgets/ui/glass_card.dart` - 3 instances
- [ ] `/lib/widgets/ui/glassmorphic_container.dart` - 4 instances
- [ ] `/lib/widgets/achievement_notification_widget.dart` - 2 instances
- [ ] `/lib/widgets/offline_sync_indicator.dart` - 3 instances

### Screen Files
- [ ] Run full search and update all screens
- [ ] Dashboard screens
- [ ] Study screens
- [ ] Exam screens
- [ ] Settings screens
- [ ] Profile screens

### Total
- **Found so far**: 24 instances
- **Estimated total**: 100+ instances across all files
- **Updated**: 0
- **Remaining**: 100+

## 🎯 Next Actions
1. Update Priority 1 files (theme.dart)
2. Update Priority 2 files (core widgets)
3. Search and update all screen files
4. Visual regression test
5. Mark task complete
