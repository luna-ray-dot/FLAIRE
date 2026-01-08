# Study Feature Fixes - Deployment Guide

## Overview
This guide provides step-by-step instructions for deploying the Study Feature fixes to production.

## Pre-Deployment Checklist

- [ ] All tests pass locally
- [ ] Code review completed and approved
- [ ] PR merged to main branch
- [ ] Firebase CLI installed and authenticated
- [ ] Backup of current Firestore indices created
- [ ] Team notified of deployment

## Deployment Steps

### Step 1: Pull Latest Changes
```bash
cd /home/runner/work/FLAIRE/FLAIRE
git checkout main
git pull origin main
```

### Step 2: Deploy Firestore Indices
```bash
firebase deploy --only firestore:indexes
```

**Expected Output:**
```
=== Deploying to '[your-project-id]'...

i  deploying firestore
i  firestore: checking indexes for [your-project-id]...
✔  firestore: all indexes deployed successfully

✔  Deploy complete!
```

**Note:** Index creation may take 5-15 minutes depending on collection size. Monitor progress in Firebase Console.

### Step 3: Verify Index Status
```bash
# Check Firebase Console > Firestore > Indexes
# Or use Firebase CLI:
firebase firestore:indexes
```

**Expected Indices:**
1. `flashcards` (userId, courseId, createdAt DESC)
2. `flashcards` (userId, courseId, topic)
3. `study_sessions` (userId, courseId, completedAt DESC)
4. `timetable_completions` (userId, completedAt DESC)

### Step 4: Deploy App (Optional - if needed)
```bash
# For web deployment
flutter build web --release
firebase deploy --only hosting

# For mobile app stores
flutter build apk --release  # Android
flutter build ios --release  # iOS
```

### Step 5: Monitor Deployment

#### 5.1. Check Index Building Progress
1. Go to Firebase Console
2. Navigate to Firestore > Indexes
3. Verify all new indices show "Building" or "Enabled"

#### 5.2. Monitor Error Logs
```bash
# View real-time logs
firebase functions:log --only firestore

# Or check Firebase Console > Crashlytics
```

#### 5.3. Test Critical Paths
1. User login
2. Document upload
3. Study session start
4. Flashcard queries
5. Session completion

### Step 6: Rollback Plan (If Needed)

If issues occur:

#### 6.1. Revert Code Changes
```bash
git revert [commit-hash]
git push origin main
```

#### 6.2. Remove New Indices
Go to Firebase Console > Firestore > Indexes and delete:
- `flashcards` (userId, courseId, createdAt DESC)
- `flashcards` (userId, courseId, topic)
- `study_sessions` (userId, courseId, completedAt DESC)
- `timetable_completions` (userId, completedAt DESC)

**Or use Firebase CLI:**
```bash
# Note: There's no direct CLI command to delete indices
# You must use the Firebase Console
```

## Post-Deployment Verification

### 1. Functionality Tests

#### Test Document Upload Flow
```bash
# Expected: Success dialog appears with course details
1. Login as test user
2. Upload a PDF document
3. Verify success dialog shows:
   - Course name
   - Number of chapters
   - Flashcards generated
   - Study time estimate
4. Click "Start Studying" button
5. Verify navigation works
```

#### Test Study Session Completion
```bash
# Expected: Data syncs across all collections
1. Start a study session
2. Review flashcards
3. Complete the session
4. Check Firestore collections:
   - study_sessions: updated with completedAt
   - user_progress: incremented counters
   - courses: updated lastStudiedAt
   - timetable_completions: new completion record
   - analytics_events: new event logged
```

#### Test Duplicate Cleanup
```bash
# Expected: Only one "My Documents" course per user
1. Create test user with duplicate courses
2. Login as test user
3. Wait for app initialization
4. Verify only oldest "My Documents" remains
```

### 2. Performance Monitoring

Monitor these metrics for 24 hours:

#### Query Performance
- Average query execution time
- 95th percentile latency
- Error rate

#### Database Operations
- Read operations per second
- Write operations per second
- Document count changes

#### User Experience
- App crash rate
- Session duration
- Feature usage metrics

### 3. User Feedback

Monitor these channels:
- In-app feedback
- App store reviews
- Support tickets
- User reports

## Monitoring Dashboard

### Firebase Console Metrics
1. **Firestore Usage**
   - Path: Firebase Console > Firestore > Usage
   - Monitor: Read/Write operations, Storage

2. **Index Status**
   - Path: Firebase Console > Firestore > Indexes
   - Monitor: Building progress, Enabled status

3. **Crashlytics**
   - Path: Firebase Console > Crashlytics
   - Monitor: Crash-free users, Error logs

4. **Analytics**
   - Path: Firebase Console > Analytics
   - Monitor: User engagement, Event counts

### Key Metrics to Watch
- Document reads: Should remain stable or decrease
- Index misses: Should be zero after indices build
- Error rate: Should not increase
- User retention: Should remain stable or improve

## Troubleshooting

### Issue: Index Building Takes Too Long
**Solution:**
- This is normal for large collections (can take hours)
- Monitor progress in Firebase Console
- Indices work in parallel, app functionality not blocked

### Issue: "Index Required" Error After Deployment
**Cause:** Index still building
**Solution:**
```bash
# Check index status
firebase firestore:indexes

# Wait for indices to finish building
# Temporarily use simpler queries as fallback
```

### Issue: Permission Denied Errors
**Cause:** Security rules not properly deployed
**Solution:**
```bash
# Verify current rules
firebase firestore:rules get

# Redeploy if needed
firebase deploy --only firestore:rules
```

### Issue: Data Not Syncing
**Cause:** completeStudySession not being called
**Solution:**
1. Check study session completion logic
2. Verify Firebase imports
3. Check console for errors
4. Review Firestore permissions

## Rollback Procedure

If critical issues are found within 1 hour:

### Immediate Rollback
```bash
# 1. Revert code
git revert [commit-hash]
git push origin main

# 2. Notify team
# Send message in team channel

# 3. Deploy reverted code
flutter build web --release
firebase deploy --only hosting

# 4. Monitor recovery
# Check error rate returns to normal
```

### Partial Rollback
If only indices are problematic:
1. Keep code changes
2. Delete problematic indices in Firebase Console
3. Fall back to existing query patterns
4. Investigate index configuration

## Success Criteria

Deployment is successful when:
- ✅ All indices show "Enabled" status
- ✅ No increase in error rate
- ✅ Query performance is stable or improved
- ✅ User feedback is positive or neutral
- ✅ No critical bugs reported
- ✅ All monitoring metrics are green

## Communication Plan

### Before Deployment
- [ ] Notify team in Slack/Discord
- [ ] Post deployment window in team calendar
- [ ] Alert support team of potential issues

### During Deployment
- [ ] Post status updates every 15 minutes
- [ ] Report any issues immediately
- [ ] Keep rollback plan ready

### After Deployment
- [ ] Post completion announcement
- [ ] Share metrics dashboard link
- [ ] Document any issues encountered
- [ ] Schedule follow-up review

## Post-Deployment Tasks

### Within 1 Hour
- [ ] Verify all indices are enabled
- [ ] Check error logs for new errors
- [ ] Test critical user flows
- [ ] Monitor key metrics

### Within 24 Hours
- [ ] Review performance metrics
- [ ] Analyze user feedback
- [ ] Check for edge cases
- [ ] Document lessons learned

### Within 1 Week
- [ ] Conduct deployment retrospective
- [ ] Update documentation
- [ ] Share metrics report
- [ ] Plan next improvements

## Support

### Emergency Contacts
- Firebase Support: https://firebase.google.com/support
- Team Lead: [contact]
- DevOps: [contact]

### Documentation
- Firebase Firestore: https://firebase.google.com/docs/firestore
- Flutter: https://flutter.dev/docs
- Project Wiki: [link]

### Monitoring Tools
- Firebase Console: https://console.firebase.google.com
- Crashlytics Dashboard: [link]
- Analytics Dashboard: [link]

---

## Deployment Completion Checklist

- [ ] Firestore indices deployed
- [ ] Indices show "Enabled" status
- [ ] All tests pass
- [ ] No new errors in logs
- [ ] Performance metrics stable
- [ ] Team notified of completion
- [ ] Documentation updated
- [ ] Monitoring dashboards configured

**Deployment Date:** _______________
**Deployed By:** _______________
**Version:** _______________
**Status:** ⬜ Success ⬜ Partial ⬜ Rollback

---

## Notes

- Index creation is asynchronous and non-blocking
- Old queries will continue to work during index building
- New optimized queries activate automatically once indices are ready
- Monitor for 24-48 hours before considering deployment complete
