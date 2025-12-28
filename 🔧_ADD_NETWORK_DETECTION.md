# 🔧 ADD NETWORK DETECTION TO AI TUTOR

## Why This Is Critical:

Your app currently **silently fails** when there's no internet. Users think features are "mixed up" when really they're just offline.

---

## STEP 1: Add connectivity_plus dependency

**File**: `pubspec.yaml`

```yaml
dependencies:
  # Existing dependencies...
  connectivity_plus: ^6.0.0  # Add this
```

Run:
```bash
flutter pub get
```

---

## STEP 2: Create Network Service

**Create new file**: `lib/services/network_service.dart`

```dart
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class NetworkService {
  static final NetworkService _instance = NetworkService._internal();
  factory NetworkService() => _instance;
  NetworkService._internal();

  final Connectivity _connectivity = Connectivity();
  bool _isOnline = true;

  bool get isOnline => _isOnline;

  Future<void> initialize() async {
    // Check initial connectivity
    await _updateConnectionStatus();

    // Listen for changes
    _connectivity.onConnectivityChanged.listen((result) {
      _updateConnectionStatus();
    });
  }

  Future<void> _updateConnectionStatus() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _isOnline = result != ConnectivityResult.none;
      print('🌐 Network status: ${_isOnline ? "ONLINE" : "OFFLINE"}');
    } catch (e) {
      _isOnline = false;
      print('❌ Network check failed: $e');
    }
  }

  /// Show offline warning to user
  static void showOfflineWarning(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.wifi_off, color: Colors.white),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'No internet connection. Some features may not work.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        duration: Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Retry',
          textColor: Colors.white,
          onPressed: () {
            // User can tap to retry
          },
        ),
      ),
    );
  }
}
```

---

## STEP 3: Update AI Chat Screen

**File**: `lib/screens/ai_tutor/unified_ai_chat_screen.dart`

### Add import:
```dart
import 'package:axiora/services/network_service.dart';
```

### Update YouTube analysis function (around line 3000):

```dart
Future<void> _handleYouTubeUrl(String url) async {
  // CHECK INTERNET FIRST
  if (!NetworkService().isOnline) {
    NetworkService.showOfflineWarning(context);
    _addMessage(
      'I cannot analyze YouTube videos while offline. Please check your internet connection.',
      isUser: false,
      messageType: MessageType.error,
    );
    return;
  }

  setState(() => _isAnalyzingYoutube = true);

  try {
    // Existing YouTube analysis code...
    final result = await _intelligenceService.analyzeYouTubeVideo(url);
    // ... rest of code
  } catch (e) {
    Logger.error('YouTube analysis failed: $e');
    _addMessage(
      'Failed to analyze video. Please try again or check your internet connection.',
      isUser: false,
      messageType: MessageType.error,
    );
  } finally {
    setState(() => _isAnalyzingYoutube = false);
  }
}
```

### Update image generation (around line 5500):

```dart
Future<void> _generateImageInBackground(String prompt) async {
  // CHECK INTERNET FIRST
  if (!NetworkService().isOnline) {
    NetworkService.showOfflineWarning(context);
    _addMessage(
      'Cannot generate images while offline. Please check your internet connection.',
      isUser: false,
      messageType: MessageType.error,
    );
    return;
  }

  // Add loading message
  final loadingMessageId = DateTime.now().millisecondsSinceEpoch.toString();
  _addMessage(
    'Generating image...',
    isUser: false,
    messageType: MessageType.loading,
  );

  try {
    // Set timeout to 90 seconds
    final result = await FirebaseFunctions.instance
        .httpsCallable('generateImageWithImagen3')
        .call({'prompt': prompt})
        .timeout(
          Duration(seconds: 90),
          onTimeout: () {
            throw TimeoutException('Image generation timed out after 90 seconds');
          },
        );

    // Remove loading message
    setState(() {
      _messages.removeWhere((m) => m.id == loadingMessageId);
    });

    // Add image message
    final imageUrl = result.data['imageUrl'];
    _addMessage(
      imageUrl,
      isUser: false,
      messageType: MessageType.image,
    );
  } catch (e) {
    // Remove loading message
    setState(() {
      _messages.removeWhere((m) => m.id == loadingMessageId);
    });

    Logger.error('Image generation failed: $e');
    
    if (e is TimeoutException) {
      _addMessage(
        'Image generation timed out. This can happen with complex prompts. Please try a simpler description.',
        isUser: false,
        messageType: MessageType.error,
      );
    } else {
      _addMessage(
        'Failed to generate image. Please check your internet connection and try again.',
        isUser: false,
        messageType: MessageType.error,
      );
    }
  }
}
```

---

## STEP 4: Initialize Network Service

**File**: `lib/main.dart`

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize network monitoring
  await NetworkService().initialize();
  
  // ... rest of initialization
  
  runApp(MyApp());
}
```

---

## STEP 5: Add Visual Feedback for Context

**File**: `lib/screens/ai_tutor/unified_ai_chat_screen.dart`

Add context indicator in app bar:

```dart
AppBar(
  title: Text('AI Tutor'),
  actions: [
    // Add context status indicator
    _buildContextStatusIndicator(),
    
    // Existing dropdown button
    IconButton(
      icon: Icon(_showSuggestedQuestions 
        ? Icons.arrow_drop_up 
        : Icons.arrow_drop_down),
      tooltip: 'Show/hide suggested questions',  // ADD TOOLTIP
      onPressed: () {
        setState(() {
          _showSuggestedQuestions = !_showSuggestedQuestions;
        });
      },
    ),
  ],
)

// Add this method:
Widget _buildContextStatusIndicator() {
  return Padding(
    padding: EdgeInsets.only(right: 8),
    child: Tooltip(
      message: 'Context awareness is running in background',
      child: Icon(
        Icons.auto_awesome,
        color: Colors.amber,
        size: 20,
      ),
    ),
  );
}
```

---

## TEST YOUR FIXES:

### 1. Test Offline Mode:
```bash
# Turn off WiFi/mobile data
# Open app → Should see "No internet" warning
```

### 2. Test YouTube:
```bash
# Turn internet back on
# Paste YouTube URL
# Should analyze successfully OR show clear error
```

### 3. Test Images:
```bash
# Type: "generate a sunset"
# Should generate OR timeout with clear message after 90s
```

---

## SUCCESS CRITERIA:

✅ App detects when offline
✅ Shows clear "No internet" warnings
✅ YouTube analysis fails gracefully with error message
✅ Image generation has 90s timeout
✅ Context indicator shows awareness is working
✅ Dropdown has tooltip explaining its purpose
