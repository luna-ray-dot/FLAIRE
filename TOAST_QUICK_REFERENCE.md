# 📋 Toast Notifications - Quick Reference

## Visual Design

### Success Toast (Green)
```
        ┌───────────────┐
        │ ✓ Connected   │  ← Green pill #43A047
        └───────────────┘
```

### Error Toast (Red)
```
        ┌─────────────────────┐
        │ ⚠ Connection timeout │  ← Red pill #E53935
        └─────────────────────┘
```

---

## Specifications

| Property | Value |
|----------|-------|
| Width | Auto (min 120px, max ~280px) |
| Height | 40px |
| Icon Size | 16px |
| Text Size | 13px (weight 500) |
| Border Radius | 24px (pill shape) |
| Horizontal Margin | 80px (centered) |
| Vertical Margin | 16px from bottom |
| Padding | 16px × 10px |
| Duration | 2 seconds |
| Opacity | 95% |
| Position | Floating, bottom-center |
| Max Lines | 1 (ellipsis if longer) |

---

## Usage

```dart
// Success
_showSuccess('Connected');
_showSuccess('Reconnected!');
_showSuccess('Transcript copied');

// Error
_showError('Connection timeout');
_showError('Reconnecting (2/5)');
_showError('No connection');
_showError('Mic timeout');
```

---

## Best Practices

### ✅ DO
- Keep messages under 40 characters
- Use concise, action-oriented language
- Include relevant emojis in success messages
- Show progress in reconnection attempts (X/5)
- Use present tense ("Connecting" not "Connecting...")

### ❌ DON'T
- Write long explanatory messages
- Use technical jargon or error codes
- Display multiple toasts simultaneously (they queue)
- Change colors (green=success, red=error)
- Override duration (2 seconds is optimal)

---

## Message Examples

### Connection Status
```
✓ Connected
✓ Reconnected!
⚠ Connection timeout
⚠ Reconnecting (2/5)
⚠ Connection lost
⚠ No connection
```

### Microphone
```
✓ Mic ready
⚠ Mic timeout
⚠ Mic permission denied
⚠ Microphone error
```

### Actions
```
✓ Transcript copied
✓ Session saved
⚠ Failed to save
⚠ Cannot copy - empty
```

---

## Size Comparison

**Before**: Full width (100% × 56px)
```
┌─────────────────────────────────────────────────────┐
│ ❗ Connection error. Attempting to reconnect...    │
└─────────────────────────────────────────────────────┘
```

**After**: Compact pill (~200px × 40px)
```
        ┌─────────────────────┐
        │ ⚠ Reconnecting...   │
        └─────────────────────┘
```

**Space Saved**: 75% less screen area! 🎯

---

## Color Codes

| Type | Color | Hex | Opacity |
|------|-------|-----|---------|
| Success | Green 600 | #43A047 | 95% |
| Error | Red 600 | #E53935 | 95% |
| Text | White | #FFFFFF | 100% |

---

## Implementation

Located in: `lib/screens/ai_tutor/live_voice_chat_screen.dart`

```dart
void _showSuccess(String message) {
  // Green pill toast with ✓ icon
  // 2 second duration, bottom-center
}

void _showError(String message) {
  // Red pill toast with ⚠ icon
  // 2 second duration, bottom-center
}
```

---

## Testing Checklist

- [x] Displays centered on all screen sizes
- [x] Auto-dismisses after 2 seconds
- [x] Text truncates with ellipsis if too long
- [x] Icon and text are clearly visible
- [x] Colors are distinct (green vs red)
- [x] Doesn't block UI interaction
- [x] Multiple toasts queue properly
- [x] Pill shape renders correctly
- [x] Works with keyboard open
- [x] Responsive on tablets

---

**Status**: ✅ Production Ready
**Date**: December 14, 2025
