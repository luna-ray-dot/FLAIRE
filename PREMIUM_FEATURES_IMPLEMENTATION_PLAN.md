# Premium Features Implementation Plan
## Gmail, Image Generation, and Video Generation

**Created:** November 18, 2025  
**Status:** SERVICES COMPLETE - UI INTEGRATION NEEDED  
**Estimated Time:** 6-8 hours

---

## Executive Summary

All three premium features are **100% implemented at the service layer** with full API integration:

✅ **Gmail Service** - OAuth2 + full Gmail API (301 lines)  
✅ **Image Generation** - Imagen 3 Fast integrated  
✅ **Video Generation** - Veo 2 integrated  

**What's Missing:** User-facing UI components for composing emails, viewing generated media, and progress indicators.

**User Requirement:** Hide all token/cost tracking from users.

---

## Current Implementation Status

### 1. Gmail Integration (80% Complete)

**Service Layer:** `/lib/services/gmail_service.dart` (301 lines)

```dart
class GmailService {
  final GoogleSignIn _googleSignIn;
  Map<String, String>? _authHeaders;
  
  /// Initialize Gmail with OAuth2
  /// Scopes: gmail.send, gmail.readonly, gmail.compose
  Future<bool> initialize() async {
    _currentUser = await _googleSignIn.attemptLightweightAuthentication();
    final token = await _currentUser?.authentication?.accessToken;
    _authHeaders = {'Authorization': 'Bearer $token'};
    return _authHeaders != null;
  }
  
  /// Send email via Gmail API
  Future<bool> sendEmail({
    required String to,
    required String subject,
    required String body,
    List<String>? cc,
    List<String>? bcc,
  }) async {
    // RFC 2822 formatted email
    // Base64url encoded
    // POST to gmail.googleapis.com/v1/users/me/messages/send
  }
  
  /// Get inbox messages
  Future<List<GmailMessage>> getInboxMessages({int maxResults = 10})
  
  /// Search emails
  Future<List<GmailMessage>> searchEmails(String query, {int maxResults = 10})
}
```

**What Works:**
- ✅ OAuth2 authentication with Google Sign-In
- ✅ Send emails via Gmail API
- ✅ Read inbox messages
- ✅ Search emails with queries
- ✅ RFC 2822 email formatting
- ✅ CC/BCC support

**What's Missing:**
- ❌ Compose email UI screen/dialog
- ❌ Inbox viewer screen
- ❌ Search interface
- ❌ Email detail view

**Current UI:** Placeholder dialog in `premium_ai_chat_screen.dart` Line 364

---

### 2. Image Generation (70% Complete)

**Service Layer:** `/lib/services/gemini_service.dart`

```dart
class GeminiService {
  /// Generate images using Imagen 3 Fast
  Future<Result<ImageGenerationResult>> generateImage({
    required String prompt,
    ImageAspectRatio aspectRatio = ImageAspectRatio.square,
    int numberOfImages = 1,
    ImageSafetyLevel safetyLevel = ImageSafetyLevel.medium,
  }) async {
    // Model: imagen-3-fast-generate-001
    // POST to generativelanguage.googleapis.com
    // Returns base64 encoded image data
    // Cost: $0.02 per image (hide from users)
  }
}
```

**What Works:**
- ✅ Imagen 3 Fast API integration
- ✅ Aspect ratio support (1:1, 16:9, 9:16, 4:3, 3:4)
- ✅ Multiple image generation (up to 4)
- ✅ Safety level controls
- ✅ Base64 image data returned
- ✅ Background task scheduling
- ✅ Notification on completion

**What's Missing:**
- ❌ Progress dialog during generation
- ❌ Image preview/display in chat
- ❌ Save to device functionality
- ❌ Share functionality
- ❌ Regenerate option
- ❌ Gallery/history view

**Current UI:** Background only - `_generateImageInBackground()` Line 269

---

### 3. Video Generation (70% Complete)

**Service Layer:** `/lib/services/gemini_service.dart`

```dart
class GeminiService {
  /// Generate videos using Veo 2
  Future<Result<VideoGenerationResult>> generateVideo({
    required String prompt,
    int durationSeconds = 5,
    VideoAspectRatio aspectRatio = VideoAspectRatio.landscape,
    VideoQuality quality = VideoQuality.standard,
    void Function(double progress)? onProgress,
  }) async {
    // Model: veo-2-generate-001
    // Duration: 2-8 seconds
    // Generation time: 2-10 minutes
    // Progress callback supported
    // Cost: $0.05 per video (hide from users)
  }
}
```

**What Works:**
- ✅ Veo 2 API integration
- ✅ Video duration control (2-8 seconds)
- ✅ Aspect ratio support (16:9, 9:16, 1:1)
- ✅ Quality settings (standard, high)
- ✅ Progress callback support
- ✅ Background task scheduling
- ✅ Notification on completion

**What's Missing:**
- ❌ Progress dialog with time estimate (2-10 min)
- ❌ Progress bar UI
- ❌ Video player for generated videos
- ❌ Save to device functionality
- ❌ Share functionality
- ❌ Regenerate option
- ❌ Gallery/history view

**Current UI:** Background only - `_generateVideoInBackground()` Line 300

---

## Implementation Plan

### Phase 1: Hide Token/Cost Tracking (Priority 1)
**Duration:** 30 minutes  
**User Requirement:** "users donot neet to see the amout of tokenns consumed at all"

#### Files to Modify:
1. `/lib/screens/ai_tutor/ai_tutor_chat_screen.dart`
   - Remove cost displays from UI
   - Remove token counters

2. `/lib/screens/premium_ai_chat_screen.dart`
   - Remove usage tracking widgets
   - Hide token consumption indicators

3. `/lib/widgets/ai_tutor/usage_display_widget.dart`
   - Hide or completely remove this widget

4. `/lib/config/ai_config.dart`
   - Keep cost tracking in backend only
   - Don't expose costs to UI layer

#### Implementation:
```dart
// BEFORE (DON'T SHOW TO USERS):
Widget _buildUsageInfo() {
  return Text('Tokens: ${conversation.tokens} • Cost: \$${conversation.cost}');
}

// AFTER (HIDE FROM USERS):
// Remove this widget entirely from all screens
```

---

### Phase 2: Gmail UI Integration
**Duration:** 2-3 hours

#### Task 2.1: Compose Email Dialog (1 hour)

**File:** `/lib/screens/premium_ai_chat_screen.dart` - Replace `_showGmailDialog()` at Line 364

```dart
Future<void> _showGmailDialog(String initialText) async {
  final toController = TextEditingController();
  final subjectController = TextEditingController();
  final bodyController = TextEditingController(text: initialText);
  
  await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(Icons.email, color: Colors.blue),
          SizedBox(width: 8),
          Text('Send Email via Gmail'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: toController,
              decoration: InputDecoration(
                labelText: 'To',
                hintText: 'recipient@example.com',
                prefixIcon: Icon(Icons.person),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            SizedBox(height: 12),
            TextField(
              controller: subjectController,
              decoration: InputDecoration(
                labelText: 'Subject',
                prefixIcon: Icon(Icons.subject),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              controller: bodyController,
              decoration: InputDecoration(
                labelText: 'Message',
                prefixIcon: Icon(Icons.message),
              ),
              maxLines: 5,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: () async {
            Navigator.pop(context);
            await _sendGmailEmail(
              to: toController.text,
              subject: subjectController.text,
              body: bodyController.text,
            );
          },
          icon: Icon(Icons.send),
          label: Text('Send'),
        ),
      ],
    ),
  );
}

Future<void> _sendGmailEmail({
  required String to,
  required String subject,
  required String body,
}) async {
  if (to.isEmpty || subject.isEmpty || body.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Please fill in all fields')),
    );
    return;
  }
  
  try {
    // Show loading
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sending email...')),
    );
    
    // Initialize Gmail service
    final gmailService = GmailService();
    final initialized = await gmailService.initialize();
    
    if (!initialized) {
      throw Exception('Gmail authentication failed. Please sign in to Google.');
    }
    
    // Send email
    final sent = await gmailService.sendEmail(
      to: to,
      subject: subject,
      body: body,
    );
    
    if (sent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Email sent successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      throw Exception('Failed to send email');
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ Error: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
```

#### Task 2.2: Inbox Viewer (Optional - 1 hour)

Create `/lib/screens/gmail_inbox_screen.dart`:

```dart
class GmailInboxScreen extends StatefulWidget {
  @override
  State<GmailInboxScreen> createState() => _GmailInboxScreenState();
}

class _GmailInboxScreenState extends State<GmailInboxScreen> {
  final GmailService _gmailService = GmailService();
  List<GmailMessage> _messages = [];
  bool _loading = true;
  
  @override
  void initState() {
    super.initState();
    _loadInbox();
  }
  
  Future<void> _loadInbox() async {
    setState(() => _loading = true);
    
    try {
      final initialized = await _gmailService.initialize();
      if (initialized) {
        final messages = await _gmailService.getInboxMessages(maxResults: 20);
        setState(() {
          _messages = messages;
          _loading = false;
        });
      }
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading inbox: $e')),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Gmail Inbox'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadInbox,
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(message.from[0].toUpperCase()),
                  ),
                  title: Text(message.subject),
                  subtitle: Text(message.snippet),
                  trailing: Text(
                    _formatDate(message.date),
                    style: TextStyle(fontSize: 12),
                  ),
                  onTap: () => _showMessageDetail(message),
                );
              },
            ),
    );
  }
}
```

---

### Phase 3: Image Generation UI
**Duration:** 1-2 hours

#### Task 3.1: Progress Dialog (30 minutes)

**File:** `/lib/screens/premium_ai_chat_screen.dart` - Update `_generateImageInBackground()`

```dart
Future<void> _generateImageInBackground(String prompt) async {
  // Show progress dialog
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Generating image with Imagen 3...'),
          SizedBox(height: 8),
          Text(
            'This usually takes 10-30 seconds',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    ),
  );
  
  try {
    final geminiService = GeminiService();
    final result = await geminiService.generateImage(
      prompt: prompt,
      aspectRatio: ImageAspectRatio.square,
      numberOfImages: 1,
    );
    
    Navigator.pop(context); // Close progress dialog
    
    if (result.isSuccess && result.data != null) {
      // Display generated image
      await _displayGeneratedImage(result.data!.images.first);
    } else {
      throw Exception(result.error ?? 'Image generation failed');
    }
  } catch (e) {
    Navigator.pop(context); // Close progress dialog
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ Error: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
```

#### Task 3.2: Image Viewer (30 minutes)

```dart
Future<void> _displayGeneratedImage(GeneratedImage image) async {
  // Decode base64 to bytes
  final imageBytes = base64Decode(image.base64Data);
  
  await showDialog(
    context: context,
    builder: (context) => Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Image display
          Container(
            constraints: BoxConstraints(maxHeight: 500),
            child: InteractiveViewer(
              child: Image.memory(
                imageBytes,
                fit: BoxFit.contain,
              ),
            ),
          ),
          
          // Action buttons
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: Icon(Icons.download),
                  onPressed: () => _saveImageToDevice(imageBytes),
                  tooltip: 'Save to device',
                ),
                IconButton(
                  icon: Icon(Icons.share),
                  onPressed: () => _shareImage(imageBytes),
                  tooltip: 'Share',
                ),
                IconButton(
                  icon: Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _saveImageToDevice(Uint8List imageBytes) async {
  // Use image_gallery_saver package
  final result = await ImageGallerySaver.saveImage(
    imageBytes,
    quality: 100,
    name: 'flaire_generated_${DateTime.now().millisecondsSinceEpoch}',
  );
  
  if (result['isSuccess']) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✅ Image saved to gallery')),
    );
  }
}
```

---

### Phase 4: Video Generation UI
**Duration:** 2 hours

#### Task 4.1: Progress Dialog with Time Estimate (1 hour)

```dart
Future<void> _generateVideoInBackground(String prompt) async {
  double progress = 0.0;
  
  // Show progress dialog
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(value: progress > 0 ? progress : null),
            SizedBox(height: 16),
            Text('Generating video with Veo 2...'),
            SizedBox(height: 8),
            Text(
              progress > 0 
                  ? '${(progress * 100).toStringAsFixed(0)}% complete'
                  : 'This may take 2-10 minutes',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            SizedBox(height: 16),
            Text(
              '⏰ Estimated time: ${_calculateRemainingTime(progress)}',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Video generation continues in background'),
                ),
              );
            },
            child: Text('Run in Background'),
          ),
        ],
      ),
    ),
  );
  
  try {
    final geminiService = GeminiService();
    final result = await geminiService.generateVideo(
      prompt: prompt,
      durationSeconds: 5,
      aspectRatio: VideoAspectRatio.landscape,
      onProgress: (p) {
        // Update progress
        if (Navigator.canPop(context)) {
          setState(() => progress = p);
        }
      },
    );
    
    if (Navigator.canPop(context)) {
      Navigator.pop(context); // Close progress dialog
    }
    
    if (result.isSuccess && result.data != null) {
      // Display generated video
      await _displayGeneratedVideo(result.data!);
    } else {
      throw Exception(result.error ?? 'Video generation failed');
    }
  } catch (e) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ Error: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}

String _calculateRemainingTime(double progress) {
  if (progress == 0) return '2-10 minutes';
  
  final estimatedTotal = 5 * 60; // 5 minutes average
  final elapsed = estimatedTotal * progress;
  final remaining = estimatedTotal - elapsed;
  
  final minutes = (remaining / 60).floor();
  final seconds = (remaining % 60).floor();
  
  return '~${minutes}m ${seconds}s remaining';
}
```

#### Task 4.2: Video Player (1 hour)

```dart
Future<void> _displayGeneratedVideo(VideoGenerationResult videoResult) async {
  // Save video to temp file
  final tempDir = await getTemporaryDirectory();
  final videoFile = File('${tempDir.path}/flaire_video_${DateTime.now().millisecondsSinceEpoch}.mp4');
  await videoFile.writeAsBytes(videoResult.videoData);
  
  // Initialize video player
  final controller = VideoPlayerController.file(videoFile);
  await controller.initialize();
  
  await showDialog(
    context: context,
    builder: (context) => Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Video player
          AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: VideoPlayer(controller),
          ),
          
          // Controls
          VideoProgressIndicator(
            controller,
            allowScrubbing: true,
            colors: VideoProgressColors(
              playedColor: Colors.blue,
              bufferedColor: Colors.grey,
            ),
          ),
          
          // Action buttons
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: Icon(
                    controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                  ),
                  onPressed: () {
                    controller.value.isPlaying
                        ? controller.pause()
                        : controller.play();
                  },
                ),
                IconButton(
                  icon: Icon(Icons.download),
                  onPressed: () => _saveVideoToDevice(videoFile),
                  tooltip: 'Save to device',
                ),
                IconButton(
                  icon: Icon(Icons.share),
                  onPressed: () => _shareVideo(videoFile),
                  tooltip: 'Share',
                ),
                IconButton(
                  icon: Icon(Icons.close),
                  onPressed: () {
                    controller.dispose();
                    Navigator.pop(context);
                  },
                  tooltip: 'Close',
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  
  controller.dispose();
}

Future<void> _saveVideoToDevice(File videoFile) async {
  final result = await ImageGallerySaver.saveFile(
    videoFile.path,
    name: 'flaire_video_${DateTime.now().millisecondsSinceEpoch}',
  );
  
  if (result['isSuccess']) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✅ Video saved to gallery')),
    );
  }
}
```

---

### Phase 5: Testing
**Duration:** 1 hour

#### Test Checklist:

**Gmail Tests:**
- [ ] OAuth2 authentication flow works
- [ ] Compose email dialog displays correctly
- [ ] Email sending succeeds
- [ ] Error handling for invalid email addresses
- [ ] Error handling for authentication failures
- [ ] No cost/token information visible

**Image Generation Tests:**
- [ ] Progress dialog shows during generation
- [ ] Generated image displays correctly
- [ ] Save to device works
- [ ] Share functionality works
- [ ] Error handling for API failures
- [ ] No cost/token information visible

**Video Generation Tests:**
- [ ] Progress dialog shows with time estimate
- [ ] Progress updates during generation
- [ ] "Run in Background" button works
- [ ] Video player displays correctly
- [ ] Play/pause controls work
- [ ] Save to device works
- [ ] Share functionality works
- [ ] Error handling for long generation times
- [ ] No cost/token information visible

**Integration Tests:**
- [ ] Quick action buttons visible in AI chat
- [ ] All features accessible from chat screen
- [ ] Generated media displays inline in conversation
- [ ] Notifications sent on background task completion

---

## Dependencies

### Required Packages:

```yaml
dependencies:
  # Already installed
  google_sign_in: ^6.1.5
  google_generative_ai: ^0.2.0
  http: ^1.1.0
  dio: ^5.3.3
  
  # May need to add
  video_player: ^2.8.1  # For video playback
  image_gallery_saver: ^2.0.3  # For saving media to device
  share_plus: ^7.2.1  # For sharing functionality
  path_provider: ^2.1.1  # For temp file storage
```

### Service Files (Already Complete):
- ✅ `/lib/services/gmail_service.dart` (301 lines)
- ✅ `/lib/services/gemini_service.dart` (494 lines)
- ✅ `/lib/services/background_task_service.dart`
- ✅ `/lib/services/notifications/notification_service.dart`

---

## Success Metrics

**Phase 1 Complete When:**
- [ ] No token/cost displays visible to users
- [ ] Backend cost tracking still functional (admin only)

**Phase 2 Complete When:**
- [ ] Users can compose and send emails via Gmail
- [ ] OAuth2 authentication works seamlessly
- [ ] Success/error messages display appropriately

**Phase 3 Complete When:**
- [ ] Users see progress while image generates
- [ ] Generated images display in high quality
- [ ] Users can save/share generated images

**Phase 4 Complete When:**
- [ ] Users see progress with time estimate during video generation
- [ ] Generated videos play smoothly
- [ ] Users can save/share generated videos
- [ ] Background mode works for long generations

**All Phases Complete When:**
- [ ] All 3 features fully functional end-to-end
- [ ] No cost/token information visible
- [ ] Error handling robust
- [ ] User experience smooth and intuitive

---

## Priority Order

1. **FIRST**: Remove token/cost displays (30 min)
2. **SECOND**: Gmail UI integration (2-3 hours)
3. **THIRD**: Image generation UI (1-2 hours)
4. **FOURTH**: Video generation UI (2 hours)
5. **FIFTH**: Testing and polish (1 hour)

**Total Estimated Time:** 6-8 hours

---

## Notes

- All service layer code is production-ready
- No need to modify API integration code
- Focus on UI/UX implementation only
- User wants zero visibility of costs/tokens
- Existing background task system works well
- Notification system already functional

---

**Next Action:** Begin Phase 1 - Remove all token/cost displays from UI
