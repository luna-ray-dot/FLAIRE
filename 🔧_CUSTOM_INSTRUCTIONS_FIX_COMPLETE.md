# 🔧 Custom Instructions - Issue Diagnosis & Fix

## 📅 Date: December 29, 2025

## 🐛 Issue Reported
"Custom instructions is not working, investigate it so even AI in the system permanently has it in mind"

---

## 🔍 Investigation Results

### ✅ Code Flow Verified

1. **User saves instructions** → `CustomInstructionsScreen`
2. **Saves to Firestore** → `AITutorProvider.saveCustomInstructions()`
3. **User sends message** → `ChatController._sendMessage()`
4. **System prompt built** → `ChatController._buildSystemPrompt()` (ASYNC)
5. **Fetches from Firestore** → `AITutorProvider.getCustomInstructions()`
6. **Appends to base prompt** → Custom instructions added
7. **Sent to AI** → `GeminiService.sendMessageStream(systemInstruction: prompt)`
8. **AI receives** → System prompt with custom instructions
9. **AI responds** → Following custom instructions

### ✅ Integration Points Confirmed

- ✅ `_buildSystemPrompt()` is called on every message (line 319, 362)
- ✅ System prompt is passed to Gemini API (line 368)
- ✅ Custom instructions are fetched from Firestore (line 559)
- ✅ Custom instructions are appended to system prompt (lines 586-599)

---

## 🐛 Bug Found & Fixed

### Issue #1: `.update()` Method Fails on Non-Existent Document

**Problem**:
```dart
// ❌ OLD CODE - Fails if document doesn't exist
await _firestore
  .collection('users')
  .doc(_currentUserId)
  .update(updateData);  // Throws error if document doesn't exist
```

**Solution**:
```dart
// ✅ NEW CODE - Creates document if doesn't exist
await _firestore
  .collection('users')
  .doc(_currentUserId)
  .set(updateData, SetOptions(merge: true));  // Creates or merges
```

**File**: `lib/providers/ai_tutor_provider.dart`  
**Line**: ~1774

**Impact**: This was likely preventing custom instructions from being saved for new users!

---

## 🔍 Added Debug Logging

### Enhanced `_buildSystemPrompt()` Method

**Added logging to track**:
```dart
Logger.info('🔧 Building system prompt with custom instructions:');
Logger.info('  - aboutMe: ${customInstructions['aboutMe']?.isNotEmpty == true ? "✅ SET" : "❌ EMPTY"}');
Logger.info('  - customInstructions: ${customInstructions['customInstructions']?.isNotEmpty == true ? "✅ SET" : "❌ EMPTY"}');
Logger.info('  - preferredStyle: ${customInstructions['preferredStyle']?.isNotEmpty == true ? "✅ SET" : "❌ EMPTY"}');

// ... build prompt ...

Logger.info('📋 Final system prompt length: ${finalPrompt.length} chars');
Logger.info('📋 Custom instructions included: ${finalPrompt.contains("CUSTOM INSTRUCTIONS")}');
```

**File**: `lib/screens/ai_tutor/controllers/chat_controller.dart`  
**Lines**: 559-604

**Now you can see** in the console if custom instructions are being loaded and included!

---

## 🧪 How to Test

### Step 1: Save Custom Instructions

1. Open AI Tutor
2. Click tune icon (⚙️) in top bar
3. Fill in fields:
   ```
   About Me: "I'm a beginner programmer learning Python"
   
   Custom Instructions: "Always explain code line-by-line with comments"
   
   Preferred Style: "Very simple language with examples"
   ```
4. Click "Save Custom Instructions"
5. Look for: "✅ Custom instructions saved successfully!"

### Step 2: Check Console Logs

After saving, check the console/terminal for:
```
✅ Custom instructions saved successfully
```

### Step 3: Send a Message

1. Ask AI: "Explain what a function is"
2. Check console for:
   ```
   🔧 Building system prompt with custom instructions:
     - aboutMe: ✅ SET
     - customInstructions: ✅ SET
     - preferredStyle: ✅ SET
   📋 Final system prompt length: 1234 chars
   📋 Custom instructions included: true
   ```

### Step 4: Verify AI Response

The AI should:
- ✅ Respond in very simple language
- ✅ Explain code line-by-line
- ✅ Include examples
- ✅ Treat you as a beginner Python programmer

---

## 📊 Firestore Data Structure

### Expected Document Structure:

```
users/{userId}
  └── preferences
      ├── customInstructions: "Always explain code line-by-line with comments"
      ├── aboutMe: "I'm a beginner programmer learning Python"
      └── preferredStyle: "Very simple language with examples"
```

### How to Verify in Firestore Console:

1. Open Firebase Console
2. Go to Firestore Database
3. Navigate to `users/{your-user-id}`
4. Check if `preferences` field exists
5. Verify the 3 sub-fields are populated

---

## 🔄 System Prompt Example

### Without Custom Instructions:
```
You are an advanced AI tutor assistant with expertise across multiple subjects.
Your role is to provide clear, accurate, and helpful educational support.

Key behaviors:
- Be encouraging and supportive
- Break down complex topics into understandable parts
...
```

### With Custom Instructions (What AI Actually Receives):
```
You are an advanced AI tutor assistant with expertise across multiple subjects.
Your role is to provide clear, accurate, and helpful educational support.

Key behaviors:
- Be encouraging and supportive
- Break down complex topics into understandable parts
...

--- USER CONTEXT ---
I'm a beginner programmer learning Python

--- CUSTOM INSTRUCTIONS (MUST FOLLOW ALWAYS) ---
Always explain code line-by-line with comments
These instructions must be applied to EVERY response.

--- PREFERRED RESPONSE STYLE ---
Very simple language with examples
```

**The AI MUST follow these instructions!**

---

## 🛠️ Troubleshooting

### Issue: "Custom instructions not saving"

**Symptoms**:
- Error message when clicking Save
- No success snackbar appears

**Solutions**:
1. ✅ **Check console for errors**
2. ✅ **Verify user is logged in** (`_currentUserId` not null)
3. ✅ **Check Firestore permissions** (user can write to own document)
4. ✅ **Fixed**: Now using `.set()` with merge instead of `.update()`

### Issue: "AI not following custom instructions"

**Symptoms**:
- Instructions saved successfully
- AI responds but doesn't follow instructions

**Debug Steps**:
1. Check console logs for:
   ```
   🔧 Building system prompt with custom instructions:
     - aboutMe: ✅ SET  (or ❌ EMPTY)
   ```
2. If showing ❌ EMPTY:
   - Check Firestore console
   - Verify data is actually saved
   - Try saving again
3. If showing ✅ SET:
   - Check if prompt includes "CUSTOM INSTRUCTIONS"
   - Verify AI model is receiving the full prompt
   - Test with very explicit instructions

### Issue: "Instructions saved but not loaded"

**Possible Causes**:
1. User logged out and back in (different user ID)
2. Firestore read permissions issue
3. Network error during fetch

**Solution**:
- Check console for: `Error fetching custom instructions: ...`
- Verify user ID matches in Firestore
- Check network tab for Firestore requests

---

## ✅ Changes Made

### File 1: `lib/providers/ai_tutor_provider.dart`

**Line ~1774**:
```dart
// CHANGED FROM:
await _firestore.collection('users').doc(_currentUserId).update(updateData);

// CHANGED TO:
await _firestore.collection('users').doc(_currentUserId)
  .set(updateData, SetOptions(merge: true));
```

### File 2: `lib/screens/ai_tutor/controllers/chat_controller.dart`

**Lines 559-604 - Added debug logging**:
- Logs when custom instructions are fetched
- Logs which fields are set vs empty
- Logs final prompt length
- Logs if custom instructions are included

---

## 🧪 Testing Checklist

- [ ] Save custom instructions without errors
- [ ] See success message appear
- [ ] Verify data in Firestore console
- [ ] Send message to AI
- [ ] Check console shows "✅ SET" for all fields
- [ ] Check console shows "Custom instructions included: true"
- [ ] Verify AI response follows instructions
- [ ] Test with different instructions
- [ ] Test with empty fields (should still work)
- [ ] Test after logout/login (should persist)

---

## 📚 Related Files

1. `lib/providers/ai_tutor_provider.dart` - Backend save/load
2. `lib/screens/ai_tutor/controllers/chat_controller.dart` - System prompt building
3. `lib/services/gemini_service.dart` - API integration
4. `lib/screens/settings/custom_instructions_screen.dart` - UI

---

## 🎯 Expected Behavior After Fix

1. ✅ Users can save custom instructions (even new users)
2. ✅ Instructions saved to Firestore with merge
3. ✅ Instructions loaded on every message
4. ✅ Instructions included in system prompt
5. ✅ AI receives and follows instructions
6. ✅ Console logs show debug information
7. ✅ Works persistently across sessions

---

## 🚀 Status

**Bug Fixed**: ✅  
**Debug Logging Added**: ✅  
**Testing Required**: Yes  
**Ready for**: `flutter run`

Run the app and test the custom instructions feature. Check the console logs to verify everything is working correctly!
