# 🔧 MARKDOWN REMOVAL SCRIPT

## Locations with Markdown Formatting (Need Manual Fix)

### Priority 1: Main AI Response Flow
- ✅ Line 946: Marketplace recommendations - FIXED
- ✅ Line 1286: Web answer header - FIXED  
- ✅ Line 1293: Sources header - FIXED
- ✅ Line 1331: Sources header - FIXED
- ✅ Line 1372: Auth error - FIXED
- ✅ Line 1385: Rate limit error - FIXED

### Priority 2: Error Messages (Lines 1420-2200)
These still contain `**bold**` formatting:

**Network Errors (Line 1427-1432):**
```dart
**Possible causes**:  →  Possible causes:
**Try**:  →  Try:
```

**Search Service Errors (Line 1438-1447):**
```dart
❌ **Search service unavailable**  →  ❌ Search service unavailable
**Issue**:  →  Issue:
**What this means**:  →  What this means:
**For developers**:  →  For developers:
```

**Web Search Failed (Line 1454-1464):**
```dart
❌ **Web search failed**  →  ❌ Web search failed
**Error**:  →  Error:
**What to try**:  →  What to try:
**Technical details**:  →  Technical details:
```

**Website Content (Line 1529):**
```dart
📄 **Website Content from: $url**  →  📄 Website Content from: $url
```

**Email Features (Line 1703-1745):**
```dart
**Subject:**  →  Subject:
**Body Preview:**  →  Body Preview:
**Quick Fix:**  →  Quick Fix:
**Alternative:**  →  Alternative:
❌ **Email Failed**  →  ❌ Email Failed
💡 **Tip:**  →  💡 Tip:
```

**YouTube Search (Line 1898-1993):**
```dart
💡 **Try**:  →  💡 Try:
**Quick Fix:**  →  Quick Fix:
**Free Tier:**  →  Free Tier:
❌ **YouTube Search Failed**  →  ❌ YouTube Search Failed
```

**Video Analysis (Line 2136-2191):**
```dart
❌ **Video Analysis Failed**  →  ❌ Video Analysis Failed
**Issue:**  →  Issue:
**What you can do:**  →  What you can do:
**Error:**  →  Error:
**What to try:**  →  What to try:
**Difficulty Level:**  →  Difficulty Level:
```

---

## Find & Replace Commands

### VS Code Find & Replace (Regex)
```
Find: \*\*([^*]+)\*\*
Replace: $1
```

This will remove all `**bold**` formatting while keeping the text.

---

## Alternative: Apply _stripMarkdown() Function

The `_stripMarkdown()` function at line 125 can strip all markdown automatically.

### How to Use:
Wrap any user-facing message with `_stripMarkdown()`:

```dart
// Before:
buffer.writeln('❌ **Video Analysis Failed**\n\n');

// After:
buffer.writeln(_stripMarkdown('❌ **Video Analysis Failed**\n\n'));
```

### OR: Apply at Message Display Time
Instead of fixing 50+ locations, apply once at display:

**In the message rendering code**, wrap content:
```dart
// Find where messages are displayed and wrap:
Text(_stripMarkdown(message.content))
```

---

## Recommended Strategy

### Option A: Bulk Find & Replace (5 minutes)
1. Open `unified_ai_chat_screen.dart`
2. Press Ctrl+H (Find & Replace)
3. Enable Regex mode
4. Find: `\*\*([^*]+)\*\*`
5. Replace: `$1`
6. Click "Replace All"

### Option B: Display-Time Stripping (2 minutes)
Find the message rendering code and wrap with `_stripMarkdown()`.

**Best location:** Where `Text(message.content)` is used to display AI messages.

---

## Testing

After applying fixes, test these scenarios:
1. Send normal message → AI response should have NO markdown
2. Trigger web search → Results should be clean
3. Analyze YouTube video → Response should be clean
4. Generate image → Status messages should be clean
5. Error scenarios → Error messages should be clean

---

**Status:** 50+ markdown instances identified  
**Recommended Fix:** Option A (Bulk Find & Replace)  
**Time Required:** 5 minutes  
**Impact:** ALL AI responses will look human-like ✅
