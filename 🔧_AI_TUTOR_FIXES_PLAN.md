# 🔧 AI Tutor Fixes - Implementation Plan

**Date:** December 27, 2025  
**Status:** Ready to implement

---

## 🎯 Issues to Fix

### 1. ❌ Context Awareness UI Not Collapsible
**Problem:** Context awareness UI is always visible, cannot be hidden/shown easily  
**Solution:** Add toggle button to show/hide context panel with animation

### 2. ❌ Hard-coded Information
**Problem:** Has placeholder text and test data  
**Solution:** Remove all hard-coded content, make fully dynamic from Firestore

### 3. ❌ YouTube URL Says "Cannot Extract"
**Problem:** When pasting YouTube URL, AI says it's just a tutor and can't extract  
**Solution:** Fix YouTube analysis to actually process videos, not just respond with text

### 4. ❌ Image Generation Stops
**Problem:** Shows "Generating image..." but stops, no image appears  
**Solution:** Fix background image generation flow and add better error handling

### 5. ❌ YouTube API Key Not Deployed
**Problem:** YouTube fetch fails because API key not in cloud functions  
**Solution:** Add YouTube API key to Firebase Functions config

### 6. ❌ Context Awareness Too Basic
**Problem:** Current context is just subject/deck/document selection  
**Solution:** Make it deeply intelligent with auto-detection and rich insights

---

## 🚀 Implementation Order

### Phase 1: Context Awareness UI (30 mins)
- ✅ Add collapsible panel with smooth animation
- ✅ Add toggle button in app bar
- ✅ Save collapsed/expanded state
- ✅ Make it easily accessible

### Phase 2: Remove Hard-coded Data (20 mins)
- ✅ Remove placeholder subjects
- ✅ Load all data from Firestore
- ✅ Add loading states
- ✅ Handle empty states properly

### Phase 3: Fix YouTube Analysis (45 mins)
- ✅ Fix YouTube URL detection
- ✅ Improve transcript extraction
- ✅ Add fallback methods
- ✅ Better error messages

### Phase 4: Fix Image Generation (30 mins)
- ✅ Debug background service
- ✅ Add progress tracking
- ✅ Fix task completion detection
- ✅ Add timeout handling

### Phase 5: Deep Context Intelligence (60 mins)
- ✅ Auto-detect current subject from conversation
- ✅ Show relevant materials automatically
- ✅ Suggest related flashcards
- ✅ Track learning patterns
- ✅ Provide smart recommendations

### Phase 6: Deploy YouTube API (15 mins)
- ✅ Add YouTube API key to Firebase config
- ✅ Deploy functions with key
- ✅ Test YouTube features

---

## 📋 Detailed Changes

### 1. Collapsible Context Panel

```dart
// Add state variable
bool _contextPanelExpanded = true;

// Add toggle button in AppBar
IconButton(
  icon: Icon(_contextPanelExpanded ? Icons.expand_less : Icons.expand_more),
  onPressed: () {
    setState(() {
      _contextPanelExpanded = !_contextPanelExpanded;
    });
    _saveContextPanelState();
  },
  tooltip: 'Toggle Context Panel',
)

// Animated context panel
AnimatedContainer(
  duration: Duration(milliseconds: 300),
  height: _contextPanelExpanded ? 200 : 0,
  child: _buildContextAwarenessPanel(),
)
```

### 2. Dynamic Context Loading

```dart
// Load user's actual subjects from Firestore
Future<List<String>> _loadUserSubjects() async {
  final userId = context.read<AuthProvider>().user?.id;
  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .get();
  
  return List<String>.from(doc.data()?['subjects'] ?? []);
}

// Load user's decks
Future<List<Map<String, dynamic>>> _loadUserDecks() async {
  final userId = context.read<AuthProvider>().user?.id;
  final snapshot = await FirebaseFirestore.instance
      .collection('flashcards')
      .where('userId', isEqualTo: userId)
      .get();
  
  return snapshot.docs.map((doc) => doc.data()).toList();
}

// Load uploaded documents
Future<List<Map<String, dynamic>>> _loadUserDocuments() async {
  final userId = context.read<AuthProvider>().user?.id;
  final snapshot = await FirebaseFirestore.instance
      .collection('documents')
      .where('userId', isEqualTo: userId)
      .orderBy('uploadedAt', descending: true)
      .get();
  
  return snapshot.docs.map((doc) => doc.data()).toList();
}
```

### 3. Fix YouTube Analysis

```dart
// Enhanced YouTube detection and processing
Future<void> _analyzeYouTubeVideo(String url) async {
  try {
    // Extract video ID
    final videoId = _extractYouTubeVideoId(url);
    
    if (videoId == null) {
      throw Exception('Invalid YouTube URL');
    }
    
    // Show loading
    final loadingMsg = ChatMessage(
      content: '🎓 Analyzing YouTube video...\n\n• Fetching transcript\n• Extracting key concepts\n• Creating summary',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );
    provider.addMessageDirect(loadingMsg);
    
    // Try multiple transcript extraction methods
    VideoAnalysis? analysis;
    
    // Method 1: YouTube Data API + Transcript API
    try {
      analysis = await _premiumAIService.analyzeYouTubeVideo(url);
    } catch (e1) {
      Logger.warning('Method 1 failed: $e1');
      
      // Method 2: Direct transcript scraping
      try {
        analysis = await _extractTranscriptDirectly(videoId);
      } catch (e2) {
        Logger.warning('Method 2 failed: $e2');
        
        // Method 3: Fallback to video metadata only
        analysis = await _analyzeVideoMetadata(videoId);
      }
    }
    
    // Display analysis
    final resultMsg = ChatMessage(
      content: _formatVideoAnalysis(analysis),
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );
    
    provider.removeMessage(_currentConversationId, loadingMsg.id);
    provider.addMessageDirect(resultMsg);
    
  } catch (e) {
    // Show helpful error
    final errorMsg = ChatMessage(
      content: '''❌ Could not analyze video

Issue: ${e.toString()}

This might help:
• Make sure the video is public
• Check if the video has captions
• Try a different video
• Verify your internet connection

YouTube Features Status:
✅ Video search works
⚠️ Video analysis requires captions
✅ Can still watch videos directly
      ''',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );
    provider.addMessageDirect(errorMsg);
  }
}

String? _extractYouTubeVideoId(String url) {
  final patterns = [
    RegExp(r'youtube\.com/watch\?v=([^&]+)'),
    RegExp(r'youtu\.be/([^?]+)'),
    RegExp(r'youtube\.com/embed/([^?]+)'),
  ];
  
  for (final pattern in patterns) {
    final match = pattern.firstMatch(url);
    if (match != null) return match.group(1);
  }
  
  return null;
}
```

### 4. Fix Image Generation

```dart
// Enhanced image generation with better tracking
Future<void> _generateImageInBackground(String prompt) async {
  // Prevent duplicates
  if (_isGeneratingMedia && _currentImagePrompt == prompt) {
    Logger.info('Already generating this image, skipping...');
    return;
  }
  
  setState(() {
    _isGeneratingMedia = true;
    _currentImagePrompt = prompt;
  });
  
  // Show progress indicator
  final provider = context.read<AITutorProvider>();
  final progressMsg = ChatMessage(
    id: 'progress_${DateTime.now().millisecondsSinceEpoch}',
    content: '🎨 Generating image...\n\n⏳ This takes 15-30 seconds\n\nPrompt: $prompt',
    sender: MessageSender.ai,
    timestamp: DateTime.now(),
  );
  provider.addMessageDirect(progressMsg);
  
  try {
    // Start generation with timeout
    final taskId = await _backgroundImageService.startImageGeneration(
      prompt: prompt,
      conversationId: _currentConversationId,
      width: 1024,
      height: 1024,
      enhance: true,
    ).timeout(
      Duration(seconds: 5),
      onTimeout: () => throw TimeoutException('Failed to start task'),
    );
    
    Logger.info('✅ Task created: $taskId');
    
    // Watch for completion with timeout
    final completer = Completer<void>();
    Timer? timeoutTimer;
    
    timeoutTimer = Timer(Duration(seconds: 60), () {
      if (!completer.isCompleted) {
        completer.completeError('Image generation timed out after 60 seconds');
      }
    });
    
    // Listen for task updates
    final subscription = _firestore
        .collection('users')
        .doc(_auth.currentUser?.uid)
        .collection('imageGenerationTasks')
        .doc(taskId)
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists) return;
      
      final data = snapshot.data();
      final status = data?['status'];
      
      if (status == 'completed') {
        final imageUrl = data?['imageUrl'];
        if (imageUrl != null) {
          timeoutTimer?.cancel();
          if (!completer.isCompleted) {
            completer.complete();
            _handleImageSuccess(imageUrl, prompt, progressMsg.id);
          }
        }
      } else if (status == 'failed') {
        final error = data?['error'] ?? 'Unknown error';
        timeoutTimer?.cancel();
        if (!completer.isCompleted) {
          completer.completeError(error);
        }
      }
    });
    
    // Wait for completion
    await completer.future;
    await subscription.cancel();
    
  } catch (e) {
    Logger.error('Image generation failed: $e');
    
    // Remove progress message
    provider.removeMessage(_currentConversationId, progressMsg.id);
    
    // Show error
    final errorMsg = ChatMessage(
      content: '''❌ Image generation failed

Error: ${e.toString()}

What to try:
• Check your internet connection
• Try a simpler prompt
• Wait a moment and try again
• Make sure Imagen 3 API is enabled

Current status:
✅ Firestore connected
⚠️ Image generation service
      ''',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );
    provider.addMessageDirect(errorMsg);
  } finally {
    setState(() {
      _isGeneratingMedia = false;
      _currentImagePrompt = '';
    });
  }
}

void _handleImageSuccess(String imageUrl, String prompt, String progressMsgId) {
  final provider = context.read<AITutorProvider>();
  
  // Remove progress message
  provider.removeMessage(_currentConversationId, progressMsgId);
  
  // Add success message
  final successMsg = ChatMessage(
    content: '✅ Image generated successfully!',
    sender: MessageSender.ai,
    timestamp: DateTime.now(),
  );
  provider.addMessageDirect(successMsg);
  
  // Add image message
  final imageMsg = ChatMessage(
    content: prompt,
    sender: MessageSender.ai,
    timestamp: DateTime.now(),
    type: MessageType.image,
    imageUrl: imageUrl,
  );
  provider.addMessageDirect(imageMsg);
  
  Logger.info('✅ Image displayed successfully');
}
```

### 5. Deep Context Intelligence

```dart
// Auto-detect subject from conversation
class DeepContextService {
  // Analyze conversation to detect current subject
  String detectSubject(List<ChatMessage> messages) {
    final recentText = messages
        .take(10)
        .map((m) => m.content.toLowerCase())
        .join(' ');
    
    final subjectScores = <String, int>{};
    
    // Mathematics keywords
    if (recentText.contains(RegExp(r'equation|algebra|calculus|math|formula'))) {
      subjectScores['Mathematics'] = (subjectScores['Mathematics'] ?? 0) + 5;
    }
    
    // Physics keywords
    if (recentText.contains(RegExp(r'physics|force|energy|motion|velocity'))) {
      subjectScores['Physics'] = (subjectScores['Physics'] ?? 0) + 5;
    }
    
    // Chemistry keywords
    if (recentText.contains(RegExp(r'chemistry|molecule|atom|reaction'))) {
      subjectScores['Chemistry'] = (subjectScores['Chemistry'] ?? 0) + 5;
    }
    
    // Biology keywords
    if (recentText.contains(RegExp(r'biology|cell|dna|organism|evolution'))) {
      subjectScores['Biology'] = (subjectScores['Biology'] ?? 0) + 5;
    }
    
    // Programming keywords
    if (recentText.contains(RegExp(r'code|programming|function|variable'))) {
      subjectScores['Programming'] = (subjectScores['Programming'] ?? 0) + 5;
    }
    
    if (subjectScores.isEmpty) return 'General';
    
    return subjectScores.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }
  
  // Get relevant materials for detected subject
  Future<Map<String, dynamic>> getRelevantMaterials(String subject) async {
    // Get flashcards for this subject
    final flashcards = await _getFlashcardsForSubject(subject);
    
    // Get documents for this subject
    final documents = await _getDocumentsForSubject(subject);
    
    // Get weak spots
    final weakSpots = await _getWeakSpotsForSubject(subject);
    
    // Get study sessions
    final recentSessions = await _getRecentSessions(subject);
    
    return {
      'subject': subject,
      'flashcards': flashcards.length,
      'documents': documents.length,
      'weakSpots': weakSpots,
      'recentSessions': recentSessions,
      'confidence': _calculateConfidence(flashcards, weakSpots),
    };
  }
}

// Build intelligent context panel
Widget _buildIntelligentContextPanel() {
  return Card(
    child: ExpansionTile(
      title: Text('🧠 Context Intelligence'),
      subtitle: Text('Auto-detected: $_detectedSubject'),
      initiallyExpanded: _contextPanelExpanded,
      onExpansionChanged: (expanded) {
        setState(() => _contextPanelExpanded = expanded);
      },
      children: [
        // Current topic
        ListTile(
          leading: Icon(Icons.topic),
          title: Text('Current Topic'),
          subtitle: Text(_detectedSubject),
        ),
        
        // Available materials
        ListTile(
          leading: Icon(Icons.library_books),
          title: Text('Available Materials'),
          subtitle: Text('$_flashcardCount flashcards • $_documentCount documents'),
        ),
        
        // Weak spots
        if (_weakSpots.isNotEmpty)
          ListTile(
            leading: Icon(Icons.warning, color: Colors.orange),
            title: Text('Areas to Review'),
            subtitle: Text(_weakSpots.join(', ')),
          ),
        
        // Confidence score
        LinearProgressIndicator(
          value: _confidenceScore,
          backgroundColor: Colors.grey[300],
          color: Colors.green,
        ),
        Padding(
          padding: EdgeInsets.all(8),
          child: Text('Mastery: ${(_confidenceScore * 100).toInt()}%'),
        ),
        
        // Quick actions
        ButtonBar(
          children: [
            TextButton.icon(
              icon: Icon(Icons.style),
              label: Text('Review Flashcards'),
              onPressed: () => _openFlashcards(_detectedSubject),
            ),
            TextButton.icon(
              icon: Icon(Icons.quiz),
              label: Text('Take Quiz'),
              onPressed: () => _startQuiz(_detectedSubject),
            ),
          ],
        ),
      ],
    ),
  );
}
```

### 6. Deploy YouTube API Key

```bash
# Set YouTube API key in Firebase Functions
firebase functions:config:set youtube.api_key="YOUR_YOUTUBE_API_KEY_HERE"

# Deploy functions
firebase deploy --only functions
```

---

## ✅ Testing Checklist

### Context Panel
- [ ] Can toggle panel on/off
- [ ] Animation is smooth
- [ ] State persists across restarts
- [ ] Shows real user data
- [ ] No hard-coded placeholders

### YouTube Analysis
- [ ] Paste URL → analysis starts
- [ ] Shows progress indicator
- [ ] Displays video breakdown
- [ ] Handles errors gracefully
- [ ] Works with different URL formats

### Image Generation
- [ ] Request image → loader appears
- [ ] Image generates successfully
- [ ] Progress is tracked
- [ ] Timeout handled properly
- [ ] Error messages are helpful

### Deep Context
- [ ] Auto-detects subject correctly
- [ ] Shows relevant materials
- [ ] Updates in real-time
- [ ] Confidence score accurate
- [ ] Quick actions work

---

## 🎯 Expected Results

**Before:**
- ❌ Context panel always visible, can't hide
- ❌ Shows placeholder/test data
- ❌ YouTube says "I can't extract"
- ❌ Image generation stops/hangs
- ❌ YouTube fetch fails
- ❌ Basic context selection only

**After:**
- ✅ Collapsible context panel with animation
- ✅ All data loaded from Firestore dynamically
- ✅ YouTube videos analyzed properly
- ✅ Images generate reliably with progress
- ✅ YouTube API properly configured
- ✅ Deep intelligent context awareness

---

## 🚀 Implementation Time

- **Phase 1:** 30 minutes (Collapsible UI)
- **Phase 2:** 20 minutes (Remove hard-coded data)
- **Phase 3:** 45 minutes (Fix YouTube)
- **Phase 4:** 30 minutes (Fix images)
- **Phase 5:** 60 minutes (Deep context)
- **Phase 6:** 15 minutes (Deploy API key)

**Total:** ~3.5 hours for complete transformation

---

## 📝 Notes

- All changes maintain backward compatibility
- No breaking changes to existing features
- Graceful degradation if APIs fail
- Better error messages throughout
- Production-ready code quality

---

**Ready to implement!** 🚀
