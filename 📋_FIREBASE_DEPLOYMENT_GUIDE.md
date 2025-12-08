# 🔥 Firebase Configuration & Deployment Guide

## 📅 Last Updated: December 7, 2025

---

## 📊 Table of Contents

1. [Firestore Setup](#firestore-setup)
2. [Storage Setup](#storage-setup)
3. [Security Rules](#security-rules)
4. [Indexes](#indexes)
5. [CORS Configuration](#cors-configuration)
6. [Deployment Commands](#deployment-commands)

---

## 🗄️ Firestore Setup

### Step 1: Create Collections

The following collections will be created automatically when the app runs:

- `user_podcasts` - User-generated podcasts
- `podcast_rag_vectors` - RAG semantic search vectors
- `podcast_analytics` - Usage analytics
- `error_logs` - Error tracking
- `user_feedback` - User feedback collection
- `analytics_events` - Custom analytics events
- `bug_reports` - Bug reports
- `feature_requests` - Feature requests

### Step 2: Deploy Firestore Indexes

```bash
# Navigate to project directory
cd /home/kali/Desktop/FLAIREmm

# Deploy Firestore indexes
firebase deploy --only firestore:indexes

# Verify indexes are being built
firebase firestore:indexes
```

### Step 3: Deploy Firestore Security Rules

```bash
# Deploy security rules
firebase deploy --only firestore:rules

# Test rules (optional)
firebase emulators:start --only firestore
```

---

## 📦 Storage Setup

### Step 1: Create Storage Buckets Structure

```
/podcasts/{userId}/{podcastId}/
  ├── audio.mp3          (podcast audio file)
  ├── mixed_audio.mp3    (audio with background music)
  └── metadata.json      (podcast metadata)

/transcripts/{userId}/{podcastId}/
  ├── transcript.txt     (plain text transcript)
  ├── transcript.srt     (SRT subtitle file)
  └── transcript.pdf     (formatted PDF transcript)

/music/{mood}/
  ├── track1.mp3         (background music tracks)
  ├── track2.mp3
  └── track3.mp3

/temp/{userId}/
  └── processing/        (temporary processing files)
```

### Step 2: Deploy Storage Security Rules

```bash
# Deploy storage rules
firebase deploy --only storage

# Verify rules
firebase storage:rules:get
```

### Step 3: Configure CORS for Audio Streaming

```bash
# Set CORS configuration for audio streaming
gsutil cors set cors.json gs://YOUR_PROJECT_ID.appspot.com

# Verify CORS configuration
gsutil cors get gs://YOUR_PROJECT_ID.appspot.com
```

Replace `YOUR_PROJECT_ID` with your actual Firebase project ID.

---

## 🔒 Security Rules

### Firestore Rules Summary

✅ **User Isolation**: Each user can only access their own data
✅ **Authentication Required**: All operations require authentication
✅ **Data Validation**: Input validation on create/update operations
✅ **Immutable Analytics**: Analytics data cannot be modified after creation
✅ **Owner-Only Operations**: Users can only modify their own resources

### Storage Rules Summary

✅ **Size Limits**: Audio files max 100MB, transcripts max 5MB
✅ **Type Validation**: Only valid audio/transcript formats accepted
✅ **User Isolation**: Users can only access their own files
✅ **Public Music**: Background music readable by all authenticated users
✅ **Admin-Only Uploads**: Music files can only be uploaded by admins

---

## 📑 Indexes

### Required Composite Indexes

1. **podcast_rag_vectors**: `userId` + `sessionId` + `createdAt`
2. **podcast_rag_vectors**: `userId` + `sessionId` + `chunkIndex`
3. **user_podcasts**: `userId` + `status` + `createdAt`
4. **user_podcasts**: `userId` + `createdAt`
5. **user_podcasts**: `userId` + `status` + `updatedAt`
6. **podcast_analytics**: `userId` + `podcastId` + `timestamp`

### Index Build Time

- Small dataset (<1000 docs): ~5 minutes
- Medium dataset (1000-10000 docs): ~30 minutes
- Large dataset (>10000 docs): ~2 hours

**Note**: Indexes build automatically. Monitor progress in Firebase Console.

---

## 🌐 CORS Configuration

### What is CORS?

Cross-Origin Resource Storage (CORS) allows your web app to access audio files from Firebase Storage.

### Configure CORS

```bash
# Install gsutil (if not already installed)
pip install gsutil

# Authenticate
gcloud auth login

# Set CORS configuration
gsutil cors set cors.json gs://YOUR_PROJECT_ID.appspot.com
```

### Verify CORS

```bash
# Check CORS configuration
gsutil cors get gs://YOUR_PROJECT_ID.appspot.com

# Expected output:
# [{"maxAgeSeconds": 3600, "method": ["GET", "HEAD", "OPTIONS"], 
#   "origin": ["*"], "responseHeader": ["Content-Type", ...]}]
```

---

## 🚀 Deployment Commands

### Initial Setup

```bash
# Login to Firebase
firebase login

# Initialize Firebase in project (if not done)
firebase init

# Select:
# ✅ Firestore
# ✅ Storage
# ✅ Functions (optional)
# ✅ Hosting (optional)
```

### Deploy Everything

```bash
# Deploy all Firebase configurations
firebase deploy

# Deploy specific components
firebase deploy --only firestore:rules
firebase deploy --only firestore:indexes
firebase deploy --only storage
```

### Test Locally (Optional)

```bash
# Start Firebase emulators
firebase emulators:start

# Emulators will run on:
# - Firestore: http://localhost:8080
# - Storage: http://localhost:9199
# - Auth: http://localhost:9099
```

---

## 📊 Monitoring Setup

### 1. Enable Firebase Crashlytics

```bash
# Add to pubspec.yaml (already added)
dependencies:
  firebase_crashlytics: ^3.4.9

# Initialize in main.dart
await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
```

### 2. Enable Firebase Analytics

```bash
# Add to pubspec.yaml (already added)
dependencies:
  firebase_analytics: ^10.8.0

# No additional setup needed - automatically initialized
```

### 3. Enable Performance Monitoring

```bash
# Add to pubspec.yaml
dependencies:
  firebase_performance: ^0.9.3+8

# Initialize in main.dart
FirebasePerformance.instance.setPerformanceCollectionEnabled(true);
```

---

## ⚙️ Rate Limiting Configuration

Rate limits are configured in `lib/config/rate_limiting_config.dart`:

```dart
// Podcast generation limits
maxPodcastsPerUserPerDay: 20
maxPodcastsPerUserPerHour: 5
maxConcurrentGenerations: 3

// API limits
maxGeminiCallsPerMinute: 60
maxElevenLabsCallsPerMinute: 10
maxRAGQueriesPerMinute: 30

// Storage limits
maxStoragePerUserGB: 5
maxPodcastsStoredPerUser: 100
```

**Enforcement**: Rate limits are enforced client-side and should also be enforced server-side using Firebase Functions.

---

## 🔍 Error Monitoring

Error monitoring is handled by `ErrorMonitoringService`:

### Features

✅ Automatic crash reporting via Crashlytics
✅ Custom error logging to Firestore
✅ Context-rich error tracking
✅ Fatal vs non-fatal error classification
✅ User-specific error tracking

### Usage

```dart
// Initialize
await ErrorMonitoringService().initialize();

// Log error
await ErrorMonitoringService().logError(
  error: exception,
  stackTrace: stackTrace,
  context: 'PodcastGeneration',
  metadata: {'podcastId': podcastId},
);

// Log fatal error
await ErrorMonitoringService().logFatalError(
  error: exception,
  context: 'CriticalFailure',
);
```

---

## 📈 Analytics Tracking

Analytics are handled by `AnalyticsService`:

### Key Events Tracked

- `podcast_generation_started`
- `podcast_generation_completed`
- `podcast_generation_failed`
- `podcast_playback` (play, pause, skip, complete)
- `podcast_shared`
- `transcript_exported`
- `voice_changed`
- `playback_speed_changed`
- `rate_limit_hit`
- `user_feedback`

### Usage

```dart
// Initialize
await AnalyticsService().initialize();

// Track event
await AnalyticsService().trackPodcastGenerationStarted(
  podcastId: podcastId,
  documentCount: 3,
  voice: 'Sarah - Soft',
  tone: 'Professional',
  pacing: 'Moderate',
  depth: 'Comprehensive',
);
```

---

## 💬 User Feedback Collection

User feedback is handled by `UserFeedbackService`:

### Features

✅ In-app feedback dialog
✅ Star rating (1-5)
✅ Optional comment
✅ Feature-specific feedback
✅ Bug reporting
✅ Feature requests

### Usage

```dart
// Show feedback dialog
await UserFeedbackService().showFeedbackDialog(
  context,
  feature: 'podcast_generator',
  podcastId: podcastId,
);

// Report bug
await UserFeedbackService().reportBug(
  title: 'Generation Failed',
  description: 'Podcast generation failed at TTS stage',
  stackTrace: stackTrace.toString(),
);

// Request feature
await UserFeedbackService().requestFeature(
  title: 'Multi-language Support',
  description: 'Support for Spanish podcasts',
  category: 'Feature',
);
```

---

## 🎯 Production Checklist

### Before Deployment

- [ ] Deploy Firestore indexes
- [ ] Deploy Firestore security rules
- [ ] Deploy Storage security rules
- [ ] Configure CORS for audio streaming
- [ ] Enable Crashlytics
- [ ] Enable Analytics
- [ ] Test rate limiting
- [ ] Test error monitoring
- [ ] Test analytics tracking
- [ ] Test user feedback collection
- [ ] Set environment variables (API keys)
- [ ] Configure backup schedule
- [ ] Set up monitoring alerts

### After Deployment

- [ ] Monitor index build progress
- [ ] Verify CORS configuration works
- [ ] Test audio streaming on web
- [ ] Monitor error logs
- [ ] Check analytics dashboard
- [ ] Review user feedback
- [ ] Monitor rate limit hits
- [ ] Check storage usage
- [ ] Review performance metrics

---

## 🆘 Troubleshooting

### Issue: Indexes Not Building

**Solution**:
```bash
# Check index status
firebase firestore:indexes

# If stuck, delete and recreate
firebase firestore:indexes:delete <index-id>
firebase deploy --only firestore:indexes
```

### Issue: CORS Errors on Web

**Solution**:
```bash
# Verify CORS is set
gsutil cors get gs://YOUR_PROJECT_ID.appspot.com

# Re-apply CORS
gsutil cors set cors.json gs://YOUR_PROJECT_ID.appspot.com
```

### Issue: Security Rules Rejecting Writes

**Solution**:
- Check Firebase Console → Firestore → Rules Monitor
- Verify user is authenticated
- Check that userId matches request.auth.uid
- Test rules in Firebase Console Rules Playground

### Issue: Rate Limits Being Hit

**Solution**:
- Check `rate_limiting_config.dart` for current limits
- Monitor Firebase Console → Analytics → Events
- Adjust limits based on usage patterns
- Consider implementing server-side rate limiting

---

## 📞 Support

For Firebase-specific issues:
- [Firebase Documentation](https://firebase.google.com/docs)
- [Firebase Support](https://firebase.google.com/support)
- [Stack Overflow - Firebase](https://stackoverflow.com/questions/tagged/firebase)

For FLAIRE podcast system issues:
- Check error logs in Firebase Console
- Review Crashlytics reports
- Check analytics dashboard
- Review user feedback collection

---

## ✅ Deployment Complete!

Your Firebase backend is now configured for production! 🎉

**Next Steps**:
1. Upload background music files to Firebase Storage
2. Test end-to-end podcast generation
3. Monitor error logs and analytics
4. Collect user feedback
5. Iterate and improve!

---

*Last updated: December 7, 2025*
*FLAIRE Podcast System v1.0*
