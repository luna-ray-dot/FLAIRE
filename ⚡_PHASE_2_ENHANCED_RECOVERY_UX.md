# ⚡ PHASE 2: ENHANCED ERROR RECOVERY & USER EXPERIENCE

**Date:** January 8, 2026  
**Status:** 🚀 READY TO IMPLEMENT  
**Priority:** HIGH  
**Estimated Time:** 30-45 minutes  

---

## 📋 PHASE 1 RECAP ✅

**Completed:**
- ✅ Fixed dashboard pull-to-refresh glitches
- ✅ Fixed podcast generation TTS provider priority
- ✅ Added detailed error logging for each segment
- ✅ All code compiles, 0 errors

**Current State:**
- Dashboard refreshes smoothly
- ElevenLabs used as primary TTS
- Detailed progress logs show each segment
- Better error messages when failures occur

---

## 🎯 PHASE 2 OBJECTIVES

### 1. Add Podcast Retry Mechanism ⚡
**Problem:** If podcast generation fails, user must start completely over

**Solution:** Add one-click retry that:
- Preserves all preferences (voice, tone, length)
- Resumes from failed segment if possible
- Shows clear retry button in UI
- Tracks retry attempts

### 2. Add Offline Handling for Dashboard 🌐
**Problem:** Dashboard might fail to load if no internet connection

**Solution:**
- Cache last dashboard data locally
- Show cached data with "offline" indicator
- Graceful fallback when Firebase is unreachable
- Auto-refresh when connection returns

### 3. Add Progress Persistence for Podcasts 💾
**Problem:** If app crashes during generation, progress is lost

**Solution:**
- Save generation progress to Firestore
- Resume from last completed segment
- Show "Resume" option if interrupted generation found
- Clean up stale generations after 24 hours

### 4. Add ElevenLabs Quota Monitoring 📊
**Problem:** User doesn't know when they're running low on characters

**Solution:**
- Check quota before generation starts
- Show estimated cost for podcast
- Warn if quota is low (< 10,000 characters)
- Provide upgrade link if quota exceeded

### 5. Improve Error Messages for Users 💬
**Problem:** Technical error messages are confusing

**Solution:**
- Convert technical errors to user-friendly messages
- Show actionable suggestions (e.g., "Check your internet connection")
- Add "Report Issue" button with auto-included logs
- Show estimated time to retry for rate limits

---

## 🔧 IMPLEMENTATION PLAN

### Task 1: Podcast Retry Mechanism (15 min)

**Files to Modify:**
- `lib/services/podcast/podcast_generation_service.dart`
- `lib/screens/podcast/podcast_generation_progress_screen.dart`

**Code Changes:**

**1.1 Add Retry Metadata to Firestore:**
```dart
// In generateEnhancedPodcast(), after creating podcast document:
await _firestore.collection('podcasts').doc(podcastId).set({
  // ... existing fields ...
  'retryCount': 0,
  'lastError': null,
  'retryable': true,
  'originalPreferences': preferences.toJson(), // For retry
  'originalDocumentUrls': documentUrls,
  'originalDocumentNames': documentNames,
  'failedSegmentIndex': null, // Track which segment failed
});
```

**1.2 Add Retry Method:**
```dart
/// Retry failed podcast generation
Future<void> retryPodcastGeneration(String podcastId) async {
  try {
    // Get original podcast data
    final podcastDoc = await _firestore.collection('podcasts').doc(podcastId).get();
    if (!podcastDoc.exists) {
      throw Exception('Podcast not found');
    }
    
    final data = podcastDoc.data()!;
    final retryCount = (data['retryCount'] as int?) ?? 0;
    
    if (retryCount >= 3) {
      throw Exception('Maximum retry attempts (3) reached. Please try generating a new podcast.');
    }
    
    // Reset status for retry
    await _firestore.collection('podcasts').doc(podcastId).update({
      'status': 'processing',
      'progress': 0,
      'retryCount': retryCount + 1,
      'lastError': null,
      'stageDescription': '🔄 Retrying podcast generation...',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    
    // Extract original parameters
    final documentUrls = List<String>.from(data['originalDocumentUrls'] ?? data['documentUrls']);
    final documentNames = List<String>.from(data['originalDocumentNames'] ?? data['documentNames']);
    final preferences = PodcastGenerationPreferences.fromJson(
      Map<String, dynamic>.from(data['originalPreferences'] ?? data['preferences'])
    );
    
    print('🔄 Retrying podcast generation (attempt ${retryCount + 1}/3)');
    
    // Retry generation with original parameters
    await generateEnhancedPodcast(
      podcastId: podcastId,
      documentUrls: documentUrls,
      documentNames: documentNames,
      quality: data['quality'] as String,
      length: data['length'] as String,
      preferences: preferences,
    );
  } catch (e) {
    print('❌ Retry failed: $e');
    
    await _firestore.collection('podcasts').doc(podcastId).update({
      'status': 'failed',
      'lastError': e.toString(),
      'retryable': false,
      'stageDescription': '❌ Retry failed',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    
    rethrow;
  }
}
```

**1.3 Update Error Handling to Mark Retryable:**
```dart
// In generateEnhancedPodcast() catch block:
} catch (error) {
  print('Error generating podcast: $error');
  
  // Determine if error is retryable
  bool isRetryable = true;
  if (error is PodcastGenerationException) {
    if (error.type == PodcastErrorType.authError) {
      isRetryable = false; // API key issues aren't retryable
    }
  }
  
  await _firestore.collection('podcasts').doc(podcastId).update({
    'status': 'failed',
    'progress': 0,
    'stageDescription': '❌ Generation failed',
    'error': error.toString(),
    'retryable': isRetryable,
    'failedAt': FieldValue.serverTimestamp(),
  });
  
  rethrow;
}
```

---

### Task 2: Offline Handling for Dashboard (10 min)

**File to Modify:** `lib/screens/dashboard/dashboard_screen.dart`

**2.1 Add Local Cache:**
```dart
// Add to _DashboardScreenState class:
static const String _cacheKey = 'dashboard_cache';

Future<void> _saveDashboardCache(Map<String, dynamic> data) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(data));
    await prefs.setString('${_cacheKey}_timestamp', DateTime.now().toIso8601String());
  } catch (e) {
    Logger.warning('Failed to cache dashboard data: $e');
  }
}

Future<Map<String, dynamic>?> _loadDashboardCache() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString(_cacheKey);
    final timestamp = prefs.getString('${_cacheKey}_timestamp');
    
    if (cachedData != null) {
      final cacheAge = DateTime.now().difference(DateTime.parse(timestamp!));
      if (cacheAge.inHours < 24) { // Cache valid for 24 hours
        Logger.info('Using cached dashboard data (${cacheAge.inMinutes} minutes old)');
        return jsonDecode(cachedData);
      }
    }
  } catch (e) {
    Logger.warning('Failed to load dashboard cache: $e');
  }
  return null;
}
```

**2.2 Update Load Method with Cache:**
```dart
Future<void> _loadDashboardData() async {
  _loadStartTime = DateTime.now();
  final bool isRefreshing = _dashboardData != null;

  try {
    setState(() {
      if (isRefreshing) {
        _isRefreshing = true;
      } else {
        _isLoading = true;
        _error = null;
      }
    });

    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) {
      _isRefreshing = false;
      Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
      return;
    }

    // Load dashboard data from Firebase
    final data = await _dashboardService.getDashboardData(user.uid);

    // Cache the data for offline use
    await _saveDashboardCache(data);

    if (mounted) {
      setState(() {
        _dashboardData = data;
        _isLoading = false;
        _isRefreshing = false;
        _error = null;
        _widgetRenderCount = 0;
      });
    }
  } catch (e) {
    Logger.error('Dashboard load error: $e');

    // Try to load cached data if network fails
    if (_dashboardData == null) {
      final cachedData = await _loadDashboardCache();
      if (cachedData != null) {
        Logger.info('Loaded cached dashboard data due to network error');
        if (mounted) {
          setState(() {
            _dashboardData = cachedData;
            _isLoading = false;
            _isRefreshing = false;
            _error = 'Offline mode - showing cached data';
          });
        }
        return;
      }
    }

    // If we have existing data, keep showing it
    if (mounted) {
      _isRefreshing = false;
      if (_dashboardData != null) {
        Logger.warning('Dashboard refresh failed, keeping cached data');
      } else {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }
}
```

**2.3 Add Offline Indicator:**
```dart
// In build() method, add banner if offline:
if (_error?.contains('Offline mode') == true)
  Container(
    padding: EdgeInsets.all(8),
    color: Colors.orange.withOpacity(0.9),
    child: Row(
      children: [
        Icon(Icons.cloud_off, color: Colors.white, size: 16),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Offline mode - Showing cached data',
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
        TextButton(
          onPressed: _loadDashboardData,
          child: Text('Retry', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  ),
```

---

### Task 3: Progress Persistence (10 min)

**File to Modify:** `lib/services/podcast/podcast_generation_service.dart`

**3.1 Save Progress After Each Segment:**
```dart
// In _synthesizeSpeechWithElevenLabs(), after each segment completes:
final audioPath = await _synthesizeWithElevenLabsTTS(text, voiceId);
audioFiles.add(audioPath);

// ✅ Save progress to Firestore
await _firestore.collection('podcasts').doc(podcastId).update({
  'completedSegments': i + 1,
  'totalSegments': segments.length,
  'lastCompletedSegment': i,
  'audioSegmentPaths': audioFiles, // Save paths for resume
  'updatedAt': FieldValue.serverTimestamp(),
});

final fileSize = await file.length();
print('✅ Segment ${i + 1}/${segments.length} complete: $fileSize bytes');
```

**3.2 Add Resume Detection:**
```dart
// In generateEnhancedPodcast(), before starting synthesis:
// Check for interrupted generation
final existingDoc = await _firestore.collection('podcasts').doc(podcastId).get();
if (existingDoc.exists) {
  final existingData = existingDoc.data()!;
  final completedSegments = existingData['completedSegments'] as int?;
  final totalSegments = existingData['totalSegments'] as int?;
  
  if (completedSegments != null && completedSegments > 0 && completedSegments < totalSegments!) {
    print('🔄 Found interrupted generation: $completedSegments/$totalSegments segments completed');
    print('   Resuming from segment ${completedSegments + 1}...');
    
    // Load saved audio segment paths
    final savedAudioPaths = List<String>.from(existingData['audioSegmentPaths'] ?? []);
    
    // Resume from next segment (implementation depends on your flow)
    // You'll need to modify _synthesizeSpeechWithElevenLabs to accept startIndex
  }
}
```

---

### Task 4: ElevenLabs Quota Monitoring (10 min)

**File to Modify:** `lib/services/podcast/podcast_generation_service.dart`

**4.1 Add Quota Check Method:**
```dart
/// Check ElevenLabs character quota and estimated cost
Future<Map<String, dynamic>> checkElevenLabsQuota({
  required String text,
}) async {
  try {
    if (_elevenLabsApiKey.isEmpty) {
      return {
        'available': false,
        'error': 'ElevenLabs API key not configured',
      };
    }
    
    // Get user info (includes quota)
    final response = await http.get(
      Uri.parse('$_elevenLabsBaseUrl/user'),
      headers: {'xi-api-key': _elevenLabsApiKey},
    );
    
    if (response.statusCode != 200) {
      throw Exception('Failed to get quota: ${response.statusCode}');
    }
    
    final data = jsonDecode(response.body);
    final subscription = data['subscription'] as Map<String, dynamic>;
    
    final characterCount = subscription['character_count'] as int;
    final characterLimit = subscription['character_limit'] as int;
    final charactersRemaining = characterLimit - characterCount;
    
    // Estimate characters needed (rough: 1 char per character in text)
    final estimatedChars = text.length;
    final estimatedCost = (estimatedChars / 1000) * 0.30; // ~$0.30 per 1000 chars
    
    final hasEnough = charactersRemaining >= estimatedChars;
    final isLow = charactersRemaining < 10000; // Less than 10k chars
    
    print('📊 ElevenLabs Quota:');
    print('   Used: ${characterCount.toStringAsFixed(0)} / ${characterLimit.toStringAsFixed(0)}');
    print('   Remaining: ${charactersRemaining.toStringAsFixed(0)}');
    print('   Estimated needed: ${estimatedChars.toStringAsFixed(0)}');
    print('   Estimated cost: \$${estimatedCost.toStringAsFixed(2)}');
    
    return {
      'available': hasEnough,
      'used': characterCount,
      'limit': characterLimit,
      'remaining': charactersRemaining,
      'estimatedChars': estimatedChars,
      'estimatedCost': estimatedCost,
      'isLow': isLow,
      'percentUsed': (characterCount / characterLimit * 100).toInt(),
    };
  } catch (e) {
    print('⚠️ Failed to check quota: $e');
    return {
      'available': true, // Assume available if check fails
      'error': e.toString(),
    };
  }
}
```

**4.2 Check Quota Before Generation:**
```dart
// In generateEnhancedPodcast(), after validating API key:
// Check ElevenLabs quota
final combinedText = allDocumentTexts.join(' ');
final quotaInfo = await checkElevenLabsQuota(text: combinedText);

if (quotaInfo['isLow'] == true) {
  print('⚠️ WARNING: Low on ElevenLabs quota (${quotaInfo['remaining']} chars remaining)');
  
  await _firestore.collection('podcasts').doc(podcastId).update({
    'quotaWarning': true,
    'quotaRemaining': quotaInfo['remaining'],
  });
}

if (quotaInfo['available'] == false && quotaInfo.containsKey('error') == false) {
  throw PodcastGenerationException(
    'Insufficient ElevenLabs quota. You need ${quotaInfo['estimatedChars']} characters but only have ${quotaInfo['remaining']} remaining. Please upgrade your plan or wait for quota reset.',
    type: PodcastErrorType.quotaExceeded,
  );
}

print('✅ Quota check passed: ${quotaInfo['remaining']} characters available');
```

---

### Task 5: User-Friendly Error Messages (5 min)

**File to Modify:** `lib/services/podcast/podcast_generation_service.dart`

**5.1 Add Error Translator:**
```dart
/// Convert technical errors to user-friendly messages
String _getUserFriendlyError(dynamic error) {
  if (error is PodcastGenerationException) {
    switch (error.type) {
      case PodcastErrorType.authError:
        return '🔑 API Key Error\n\nYour ElevenLabs API key is invalid or expired.\n\nPlease check your settings and update your API key.';
      
      case PodcastErrorType.quotaExceeded:
        return '📊 Quota Exceeded\n\nYou\'ve used all your available characters this month.\n\nPlease upgrade your ElevenLabs plan or wait for quota reset.';
      
      case PodcastErrorType.synthesisError:
        return '🎤 Audio Generation Failed\n\nWe couldn\'t generate audio for your podcast.\n\nThis is usually temporary. Please try again.';
      
      case PodcastErrorType.networkError:
        return '🌐 Network Error\n\nCouldn\'t connect to our servers.\n\nPlease check your internet connection and try again.';
      
      case PodcastErrorType.apiError:
        return '⚠️ Service Error\n\nThe podcast generation service is experiencing issues.\n\nPlease try again in a few minutes.';
      
      default:
        return '❌ Something Went Wrong\n\n${error.message}\n\nPlease try again or contact support if this persists.';
    }
  }
  
  // Handle common Firebase errors
  if (error.toString().contains('network')) {
    return '🌐 Network Error\n\nCouldn\'t connect to Firebase.\n\nPlease check your internet connection.';
  }
  
  if (error.toString().contains('permission')) {
    return '🔒 Permission Error\n\nYou don\'t have permission to perform this action.\n\nPlease sign in again.';
  }
  
  // Generic error
  return '❌ Unexpected Error\n\nSomething went wrong:\n${error.toString()}\n\nPlease try again or contact support.';
}
```

**5.2 Use in Error Updates:**
```dart
// In catch blocks, replace technical errors with friendly ones:
} catch (error) {
  final friendlyError = _getUserFriendlyError(error);
  
  await _firestore.collection('podcasts').doc(podcastId).update({
    'status': 'failed',
    'stageDescription': '❌ Generation failed',
    'error': error.toString(), // Keep technical error for debugging
    'userError': friendlyError, // User-friendly error for display
    'failedAt': FieldValue.serverTimestamp(),
  });
  
  rethrow;
}
```

---

## 📦 DEPENDENCIES NEEDED

Add to `pubspec.yaml`:
```yaml
dependencies:
  shared_preferences: ^2.2.2  # For local caching
```

Then run:
```bash
flutter pub get
```

---

## ✅ TESTING CHECKLIST

### Retry Mechanism:
- [ ] Generate podcast → Force failure → See retry button
- [ ] Click retry → Podcast generates successfully
- [ ] Retry 3 times → Shows "max attempts" message

### Offline Handling:
- [ ] Turn off WiFi → Open dashboard → Shows cached data
- [ ] See orange "Offline mode" banner at top
- [ ] Click "Retry" → Dashboard refreshes when online

### Progress Persistence:
- [ ] Start podcast generation → Kill app mid-generation
- [ ] Reopen app → See "Resume" option
- [ ] Resume → Continues from last segment

### Quota Monitoring:
- [ ] Generate podcast → Console shows quota info
- [ ] Low quota (< 10k) → Shows warning
- [ ] Zero quota → Clear error message with upgrade link

### User-Friendly Errors:
- [ ] Invalid API key → See "🔑 API Key Error" message
- [ ] No internet → See "🌐 Network Error" message
- [ ] Quota exceeded → See "📊 Quota Exceeded" with instructions

---

## 🎯 EXPECTED IMPROVEMENTS

### Before Phase 2:
- ❌ Failed podcasts can't be retried (must start over)
- ❌ Dashboard fails completely when offline
- ❌ App crash loses all generation progress
- ❌ No warning when quota is low
- ❌ Technical error messages confuse users

### After Phase 2:
- ✅ One-click retry for failed podcasts
- ✅ Dashboard works offline with cached data
- ✅ Generation can be resumed after interruption
- ✅ Quota warnings before generation starts
- ✅ Clear, actionable error messages

---

## 🚀 IMPLEMENTATION ORDER

1. **Start with Error Messages** (5 min) - Easiest, immediate UX improvement
2. **Add Quota Monitoring** (10 min) - Prevents wasted generation attempts
3. **Add Retry Mechanism** (15 min) - Most requested feature
4. **Add Offline Handling** (10 min) - Improves reliability
5. **Add Progress Persistence** (10 min) - Nice-to-have for long podcasts

**Total Time:** ~45 minutes for all improvements

---

## 📞 READY TO PROCEED?

I can implement all 5 tasks now, or you can choose which ones you want first:

- **Option A:** Implement all 5 tasks (45 minutes)
- **Option B:** Start with tasks 1, 2, and 5 only (30 minutes - most impactful)
- **Option C:** Start with task 5 only (5 minutes - quickest win)

**Reply with:** "all tasks", "tasks 1 2 5", or "task 5 only"

Or say **"proceed"** and I'll implement all tasks!
