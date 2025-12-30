# ⚡ Quick Test Guide - AI Tutor Fixes

## 🚀 How to Test All 5 Fixes

### Before Testing
1. **Hot Restart** the app: `r` in terminal or restart button
2. Navigate to **AI Tutor** screen
3. Have an active conversation ready

---

## 1️⃣ TTS Stop Button (15 seconds)
1. Type or select any text in AI tutor
2. Tap **"Read Aloud"** button (speaker icon)
3. Wait for audio to start playing
4. **Immediately tap "Stop Reading"** button
5. ✅ **Expected**: Audio stops instantly

---

## 2️⃣ YouTube Fullscreen (30 seconds)
1. Ask AI tutor: "Show me a video about machine learning"
2. Tap on any YouTube video result
3. Video opens in in-app player
4. Tap **fullscreen button** (expand icon)
5. ✅ **Expected**: 
   - No "bottom overflowed by 293 pixels" error
   - Screen uses full width/height
   - Safe area padding on notched devices

---

## 3️⃣ Orientation Lock/Unlock (30 seconds)
1. Open any YouTube video in AI tutor
2. Tap **fullscreen button**
3. ✅ **Expected**: Screen rotates to landscape automatically
4. Tap **exit fullscreen** (or back button)
5. ✅ **Expected**: Screen returns to portrait immediately
6. Close the video dialog
7. ✅ **Expected**: Portrait orientation maintained

---

## 4️⃣ Edit Title Long-Press (45 seconds)
1. Tap **conversation history icon** (sidebar)
2. Find any conversation in the list
3. **Long-press** (hold) on the conversation
4. ✅ **Expected**: Popup menu appears with "Edit Title" option
5. Tap **"Edit Title"**
6. ✅ **Expected**: Edit dialog appears
7. Change the title to "Test Conversation"
8. Tap **"Save"**
9. ✅ **Expected**: 
   - Sidebar shows new title
   - App bar updates if current conversation
   - Changes saved to Firestore

**Verify app bar**: Title should NOT be editable there anymore!

---

## 5️⃣ Video Quality Selector (1 minute)
1. Open any YouTube video in AI tutor
2. Look at **bottom controls** of video player
3. Find **HD/Quality icon** (new button next to playback speed)
4. Tap the **quality button**
5. ✅ **Expected**: Bottom sheet opens showing:
   - ✨ **Auto** (Recommended) - with blue badge
   - 📺 **1080p** - Full HD (Best quality)
   - 📺 **720p** - HD
   - 📺 **480p** - Standard Definition
   - 📺 **360p** - Lower quality (Saves data)
   - 📺 **240p** - Very low quality (Minimum data)
6. Tap **Auto**
7. ✅ **Expected**: 
   - Bottom sheet closes
   - Snackbar confirms "Auto quality is already enabled"
8. Open quality selector again
9. Tap **1080p**
10. ✅ **Expected**: 
    - Bottom sheet closes
    - Snackbar: "Selected 1080p. YouTube player will attempt to stream..."

---

## ⚠️ Known Limitations

### Quality Selector
- **Note**: The `youtube_player_flutter` package doesn't support programmatic quality changes
- Quality is automatically managed by YouTube based on your connection
- The UI provides user awareness and is ready for future enhancement
- Selections are logged but quality remains auto-managed

---

## 🐛 If Something Doesn't Work

### TTS Doesn't Stop
- Check if both `AITutorTTSService` and `FlutterTTS` are initialized
- Look for errors in terminal
- Try with both premium and fallback voices

### Fullscreen Still Overflows
- Check device resolution
- Look for "RenderFlex overflowed" warnings
- Test on different devices (notched vs non-notched)

### Orientation Stuck
- Force close the app completely
- Check `SystemChrome` logs in terminal
- Manually rotate device to test sensor

### Edit Title Not Working
- Check Firestore connection
- Verify user is logged in
- Check terminal for conversation lookup errors

### Quality Button Not Visible
- Scroll the bottom controls horizontally
- Check between RemainingDuration and PlaybackSpeedButton
- Look for HD icon

---

## 📝 Testing Device
- **Model**: SM S938W (Samsung)
- **OS**: Android 35
- **Resolution**: 1440x3120
- **Features**: Notched display, auto-rotate sensor

---

## ✅ Success Criteria

All 5 fixes should:
- ✅ Work without errors
- ✅ Feel smooth and responsive
- ✅ Not cause any new issues
- ✅ Match expected behavior exactly

**Total Test Time**: ~3-4 minutes for all features

---

**Last Updated**: December 29, 2024
