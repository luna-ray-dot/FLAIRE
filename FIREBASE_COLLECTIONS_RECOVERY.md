# 🔥 Firebase Collections Recovery Plan

## 🗑️ What You Deleted
- `flashcards` collection ❌
- `exams` collection ❌
- `cards` collection ❌ (might be duplicate/old structure)

## 📊 Collections Status Analysis

### 🎯 CRITICAL COLLECTIONS (For Study/Flashcard Feature)

These MUST exist for the study feature to work:

#### 1. ✅ `courses` - Course Information
**Status**: Should still exist (not deleted)
**Created by**: `adaptive_learning_service.dart`
**Contains**: Course metadata, chapters, estimated hours
**Query**: `where('userId', '==', userId).orderBy('createdAt', desc: true)`

#### 2. ❌ `flashcards` - Top-level Flashcards (DELETED - NEEDS RECREATION)
**Status**: DELETED - Will be recreated on document upload
**Created by**: `document_to_study_pipeline_service.dart:1564`
**Contains**: Flashcard content with userId, courseId, lessonId
**Fields**: concept, question, options, correctAnswer, explanation, etc.
**NEW**: Now has composite index for userId + courseId

#### 3. ❌ `exams` - Exam Definitions (DELETED - NEEDS RECREATION)
**Status**: DELETED - Will be recreated on document upload
**Created by**: `document_to_study_pipeline_service.dart:1045`
**Contains**: Exam metadata linked to courses
**Fields**: userId, title, subject, totalPoints, questions, status

#### 4. ✅ `timetables` - Study Schedules
**Status**: Should still exist (not deleted)
**Created by**: `ai_timetable_service.dart`
**Contains**: Lesson schedules, study sessions
**Query**: `where('userId', '==', userId)`

### 📚 SUPPORTING COLLECTIONS (Used by Study Feature)

These support the study feature but aren't critical for initial testing:

#### 5. ✅ `study_sessions` - Session History
**Status**: Likely exists
**Purpose**: Track completed study sessions
**Created by**: Study providers during sessions

#### 6. ✅ `study_goals` - User Study Goals
**Status**: Likely exists
**Purpose**: Goal tracking and progress

#### 7. ✅ `documents` - Uploaded Documents
**Status**: Should exist
**Purpose**: Store document metadata
**Created by**: Document upload service

#### 8. ✅ `users/{userId}/spaced_repetition` - Spaced Repetition Data
**Status**: Subcollection - should exist
**Purpose**: Track flashcard repetition state per lesson
**Created by**: Pipeline during flashcard generation

### 🎮 OPTIONAL COLLECTIONS (Not Required for Basic Study)

These are for extra features:

- `achievements` - Gamification
- `battles` / `battle_results` - Competitive features
- `leaderboard` - Rankings
- `friends` / `study_buddies` - Social features
- `groups` / `group_messages` - Group study
- `podcasts` - Audio content
- `voice_notes` - Voice recordings
- `ai_tutor_conversations` - AI chat history
- And 200+ other features...

## 🔧 Recovery Strategy

### Option 1: Upload New Document (RECOMMENDED)
**This will automatically recreate everything you need!**

When you upload a document, the pipeline will create:
1. ✅ Course document in `/courses`
2. ✅ Flashcards in `/flashcards` (with new index!)
3. ✅ Exam in `/exams`
4. ✅ Timetable in `/timetables`
5. ✅ Spaced repetition data in `/users/{userId}/spaced_repetition`

**Timeline**: ~3-5 minutes per document

### Option 2: Batch Recovery (If Needed)
If you had multiple courses and want them back:

1. Re-upload each document one by one
2. Pipeline will regenerate all data
3. Each upload takes 3-5 minutes

### Option 3: Restore from Backup (If Available)
Check Firebase Console → Backups → Restore

## 📋 What Happens During Document Upload

```
Step 1: Document Processing
  ↓ Extract text & analyze
  
Step 2: Course Creation
  ↓ Creates: /courses/{courseId}
  
Step 3: Timetable Generation
  ↓ Creates: /timetables/{timetableId}
  ↓ Creates: /exams/{examId}
  
Step 4: Flashcard Generation (WITH INDEX!)
  ↓ Creates: /flashcards/{flashcardId} × 25+ cards
  ↓ Each with: userId, courseId, lessonId
  
Step 5: Spaced Repetition Setup
  ↓ Creates: /users/{userId}/spaced_repetition/{lessonId}
  
Step 6: Queue Initialization
  ↓ Ready for study!
```

## ✅ Verification Checklist

After uploading a new document, verify these collections exist:

- [ ] `/courses` - Should have your course
- [ ] `/flashcards` - Should have 25+ flashcards
- [ ] `/exams` - Should have exam document
- [ ] `/timetables` - Should have timetable
- [ ] `/users/{userId}/spaced_repetition` - Should have lesson data

### How to Verify in Firebase Console

1. Go to: https://console.firebase.google.com/project/maxx-a1e63/firestore/data
2. Check each collection listed above
3. Verify documents have correct fields
4. Confirm userId matches your auth ID: `kILY7vn0vJPbrh9Sbe7X93uvbW43`

## 🎯 Ready to Test?

### Prerequisites
- [x] Composite index deployed ✅
- [x] Old data deleted (clean slate) ✅
- [ ] App hot restarted (pending)
- [ ] New document ready to upload (pending)

### Test Procedure
1. Hot restart app
2. Upload document
3. Wait for pipeline completion
4. Check Firebase Console (verify collections created)
5. Check study screen (verify course visible)
6. Start study session (verify flashcards load)

## 🚨 Important Notes

### About the `cards` Collection
The `cards` collection you deleted might have been:
- Old/deprecated structure
- Duplicate data
- From a different feature

It's **not used by the current study pipeline**, so don't worry about it!

### About Subcollections
Some data is stored in subcollections under `/users/{userId}/`:
- `spaced_repetition` - Per-lesson spaced repetition state
- `courses` - Some providers use user-nested courses
- `scheduled_sessions` - Scheduled study times
- `profile` - User profile data

These are NOT top-level collections, so they weren't affected by your deletion.

## 📊 Collection Count
Your app uses **200+ collections** for all features combined.

**For basic study/flashcard functionality, you only need 5-6 core collections.**

The rest are for:
- Social features (friends, groups, messages)
- Gamification (achievements, battles, leaderboards)
- Advanced features (AI tutor, podcasts, voice notes)
- Analytics and tracking
- Marketplace and monetization

## 🎉 Next Steps

1. **Hot restart** your app (to load new code)
2. **Upload** a new document
3. **Watch** the pipeline create everything
4. **Verify** in Firebase Console
5. **Test** in study screen

Everything will be recreated automatically! 🚀

---

*Generated: January 21, 2026*
*Collections analyzed: 200+*
*Critical collections for study: 5-6*
*Recovery method: Re-upload documents*
