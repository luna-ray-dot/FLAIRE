# 🎯 YouTube Study Materials - Quick Test Commands

## ✅ FULL STUDY MATERIALS (2-3 min, NotebookLM-style)

Copy & paste these into the AI Tutor chat:

```
Create study materials from https://youtube.com/watch?v=VIDEO_ID
```

```
Generate lessons from https://youtu.be/VIDEO_ID
```

```
Make flashcards from https://youtube.com/watch?v=VIDEO_ID
```

```
Create comprehensive study materials from https://youtu.be/VIDEO_ID
```

```
Generate detailed lessons and practice questions from https://youtube.com/watch?v=VIDEO_ID
```

```
Analyze this like notebooklm: https://youtube.com/watch?v=VIDEO_ID
```

```
Create a complete course from https://youtu.be/VIDEO_ID
```

```
Make study materials and timetable from https://youtube.com/watch?v=VIDEO_ID
```

---

## ⚡ QUICK ANALYSIS (30-60 sec, existing feature)

Copy & paste these into the AI Tutor chat:

```
https://youtube.com/watch?v=VIDEO_ID
```

```
Analyze https://youtu.be/VIDEO_ID
```

```
Summarize https://youtube.com/watch?v=VIDEO_ID
```

```
What's this video about? https://youtube.com/watch?v=VIDEO_ID
```

---

## 🎓 Recommended Test Videos

### Khan Academy - Algebra Basics (5 min)
```
Create study materials from https://youtube.com/watch?v=NybHckSEQBI
```

### CrashCourse - Introduction to Economics (10 min)
```
Generate lessons from https://youtube.com/watch?v=3ez10ADR_gM
```

### 3Blue1Brown - Neural Networks (15 min)
```
Make comprehensive study materials from https://youtube.com/watch?v=aircAruvnKk
```

### MIT OpenCourseWare - Linear Algebra (short clip)
```
Create detailed lessons from https://youtube.com/watch?v=ZK3O402wf1c
```

---

## 🔍 What to Check

### During Processing (2-3 minutes):
- ✅ Progress updates appear (0% → 25% → 45% → 65% → 85% → 95% → 100%)
- ✅ Stage descriptions are clear
- ✅ UI stays responsive
- ✅ No crashes or freezes

### After Success:
- ✅ Success message shows lesson count
- ✅ Success message shows flashcard count
- ✅ Success message shows study plan duration
- ✅ Next steps are listed

### In Firebase Console:
Go to: https://console.firebase.google.com/project/YOUR_PROJECT/firestore

Check these collections:
- ✅ `users/{userId}/youtube_study_materials/{id}` - Study material metadata
- ✅ `youtube_study_materials/{id}/lessons/{lessonId}` - Individual lessons
- ✅ `users/{userId}/flashcards/{flashcardId}` - Generated flashcards
- ✅ `users/{userId}/exams/{examId}` - Study timetable exam entry

---

## 🚀 Quick Test Script

1. **Copy this command:**
   ```
   Create study materials from https://youtube.com/watch?v=aircAruvnKk
   ```

2. **Paste into AI Tutor chat**

3. **Watch for:**
   - User message appears
   - AI response starts: "🎬 Analyzing video..."
   - Progress updates every 20-30 seconds
   - Success message after 2-3 minutes

4. **Verify in Firebase:**
   - New document created in `youtube_study_materials`
   - Sub-collection `lessons` populated
   - Flashcards added to user's collection

5. **Check app UI:**
   - Go to Study Dashboard → Should show new materials
   - Go to Flashcards → Should show new cards
   - Go to Timetable → Should show study plan

---

## ⚠️ Edge Cases to Test

### Videos Without Captions
```
Create study materials from https://youtube.com/watch?v=PRIVATE_VIDEO_ID
```
**Expected:** Error message: "This video doesn't have captions available"

### Very Short Video (<2 min)
```
Create study materials from https://youtube.com/watch?v=SHORT_VIDEO_ID
```
**Expected:** Still generates materials, but fewer lessons (2-3 instead of 5-7)

### Invalid URL
```
Create study materials from https://youtube.com/watch?v=INVALID
```
**Expected:** Error message: "Could not extract video transcript"

### Just URL (no keywords)
```
https://youtube.com/watch?v=aircAruvnKk
```
**Expected:** Quick analysis only (30-60 seconds, no lessons/flashcards)

---

## 🎯 Success Checklist

- [ ] Full study materials generate successfully
- [ ] Quick analysis still works
- [ ] Progress updates appear smoothly
- [ ] Success message is clear and accurate
- [ ] Firebase documents are created correctly
- [ ] Error messages are helpful
- [ ] App doesn't crash during processing
- [ ] Results are viewable in study dashboard

---

**Status:** ✅ Ready for Testing  
**Date:** December 27, 2025  
**Feature:** YouTube → NotebookLM Study Materials
