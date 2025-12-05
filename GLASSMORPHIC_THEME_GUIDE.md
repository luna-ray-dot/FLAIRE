# Quick Reference: Glassmorphic Theme Usage

## 🎨 How to Apply the Theme

### For Scrollable Screens (Most Common)

```dart
import '../../widgets/common/glassmorphic_background.dart';

@override
Widget build(BuildContext context) {
  return GlassmorphicScrollableScreen(
    child: Stack(
      children: [
        Scaffold(
          backgroundColor: Colors.transparent,
          body: CustomScrollView(...),
        ),
        // Add Positioned widgets for overlays
      ],
    ),
  );
}
```

### For Simple Screens (No Scrolling)

```dart
import '../../widgets/common/glassmorphic_background.dart';

@override
Widget build(BuildContext context) {
  return Scaffold(
    body: GlassmorphicBackground(
      child: YourContent(),
    ),
  );
}
```

### For Custom Opacity

```dart
GlassmorphicBackground(
  opacityLevel: 0.15, // 15% opacity instead of default 10%
  child: YourContent(),
)
```

## 🎯 AppBar Styling

### Standard AppBar with Glassmorphic Theme

```dart
SliverAppBar(
  backgroundColor: Colors.black.withValues(alpha: 0.3),
  flexibleSpace: FlexibleSpaceBar(
    title: Text(
      'Your Title',
      style: TextStyle(color: Colors.white),
    ),
    background: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
            Theme.of(context).colorScheme.secondary.withValues(alpha: 0.2),
          ],
        ),
      ),
    ),
  ),
)
```

## 📋 Migration Checklist for New Screens

When creating a new screen or updating an existing one:

1. **Import the component**:
   ```dart
   import '../../widgets/common/glassmorphic_background.dart';
   ```

2. **Remove old imports**:
   - ❌ `import '../../widgets/universal/gradient_scaffold.dart';`
   - ❌ `import '../../providers/gradient_theme_provider.dart';`

3. **Replace GradientScaffold**:
   ```dart
   // Old
   return GradientScaffold(body: ...);
   
   // New
   return GlassmorphicScrollableScreen(child: Stack(...));
   ```

4. **Make Scaffold transparent**:
   ```dart
   Scaffold(
     backgroundColor: Colors.transparent,
     ...
   )
   ```

5. **Update AppBar** (if present):
   ```dart
   backgroundColor: Colors.black.withValues(alpha: 0.3),
   ```

## 🎨 Color Reference

| Element | Color Value | Alpha | Purpose |
|---------|-------------|-------|---------|
| Background | Theme colors | 0.1 (10%) | Main screen background |
| AppBar Background | Black | 0.3 (30%) | Semi-transparent header |
| AppBar Gradient | Primary/Secondary | 0.2 (20%) | Subtle AppBar decoration |
| AI Tutor | Theme colors | 0.08 (8%) | Extra subtle for chat UI |

## 🚫 What NOT to Do

### ❌ DON'T Use These (Old Pattern)
```dart
// Don't use animated gradients
AnimatedContainer(
  decoration: BoxDecoration(
    gradient: gradientProvider.currentGradient,
  ),
)

// Don't use GradientScaffold
GradientScaffold(...)

// Don't use bright color values
colors: [
  Color(0xFF1A237E),
  Color(0xFF4A148C),
]
```

### ✅ DO Use These (New Pattern)
```dart
// Use glassmorphic background
GlassmorphicScrollableScreen(...)

// Use transparent scaffolds
Scaffold(backgroundColor: Colors.transparent)

// Use theme colors with low alpha
Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
```

## 💡 Pro Tips

1. **Scrolling Screens**: Always use `GlassmorphicScrollableScreen` to prevent background glitches

2. **Bottom Navigation**: Keep `Positioned` widgets OUTSIDE the Scaffold:
   ```dart
   Stack(
     children: [
       Scaffold(...),
       Positioned(...), // Outside scaffold!
     ],
   )
   ```

3. **Loading Screens**: Use simple `GlassmorphicBackground` since they don't scroll

4. **Consistency**: Use default opacity (0.1) unless there's a specific UX reason

5. **Performance**: Fixed backgrounds perform better than animated gradients

## 🔧 Common Issues & Solutions

### Issue: Background moves when scrolling
**Solution**: Use `GlassmorphicScrollableScreen` instead of wrapping content directly

### Issue: Bottom nav hidden behind content
**Solution**: Add padding at bottom of scrollable content:
```dart
const SizedBox(height: 100), // Space for bottom nav
```

### Issue: AppBar too transparent
**Solution**: Use `Colors.black.withValues(alpha: 0.3)` for better visibility

### Issue: Colors too bright
**Solution**: Ensure alpha is ≤ 0.2 for subtle effect

## 📚 Examples in Codebase

See these files for working examples:
- Dashboard: `/lib/screens/dashboard/dashboard_screen.dart`
- Study: `/lib/screens/study/study_screen.dart`
- Exams: `/lib/screens/exams/exams_screen.dart`
- AI Tutor: `/lib/screens/ai_tutor/ai_tutor_main_screen.dart`

---

**Quick Start**: Copy the "For Scrollable Screens" code above to get started!
