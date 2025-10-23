# 🚀 Quick Integration Guide: Add AI Chatbot to Dashboard

## Step 1: Add the Draggable Button to Dashboard

Open your `lib/screens/dashboard/student_dashboard_screen.dart` file and add the draggable AI assistant:

```dart
import '../widgets/draggable_ai_assistant.dart';

// ... existing code ...

@override
Widget build(BuildContext context) {
  return Scaffold(
    body: Stack(  // Wrap your existing content in a Stack
      children: [
        // Your existing dashboard content
        SingleChildScrollView(
          child: Column(
            children: [
              // ... all your existing dashboard widgets ...
            ],
          ),
        ),
        
        // Add the draggable AI assistant button
        const DraggableAIAssistant(),
      ],
    ),
  );
}
```

## Step 2: Alternative - Add to Bottom Navigation

If you prefer a fixed position, you can add it to your navigation bar:

```dart
floatingActionButton: FloatingActionButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PremiumAIChatScreen(),
      ),
    );
  },
  child: Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
      ),
      shape: BoxShape.circle,
    ),
    child: const Icon(Icons.auto_awesome),
  ),
),
```

## Step 3: Add to Main App Navigation

Or add it to your drawer menu:

```dart
// In your app drawer
ListTile(
  leading: const Icon(Icons.auto_awesome, color: Color(0xFF6366F1)),
  title: const Text('AI Assistant'),
  onTap: () {
    Navigator.pop(context); // Close drawer
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PremiumAIChatScreen(),
      ),
    );
  },
),
```

## Step 4: Test the Integration

1. **Run the app**
   ```bash
   flutter run
   ```

2. **Test the draggable button:**
   - Drag it around the screen
   - Release it to save position
   - Restart app to verify position is saved
   - Tap to open the AI chat

3. **Test voice input:**
   - Tap the microphone icon in chat
   - Speak a question
   - See real-time transcription
   - Tap send

4. **Test TTS (Text-to-Speech):**
   - Send a message
   - Wait for AI response
   - Tap the speaker icon on the response
   - Listen to it being read aloud

5. **Test chat history:**
   - Tap the menu icon (top left)
   - See all conversations
   - Search for conversations
   - Create new conversation
   - Delete old conversations

6. **Test background generation:**
   - Type: "generate image of a sunset"
   - Watch the background task indicator
   - Leave the screen
   - Wait for notification (when backend is implemented)

7. **Test web search:**
   - Ask: "What is the weather in New York?"
   - AI will search the internet automatically
   - See results in response

8. **Test message actions:**
   - Copy a message (clipboard)
   - Share a conversation
   - Speak an AI response

## Step 5: Customize (Optional)

### Change Button Position
Edit `/lib/widgets/draggable_ai_assistant.dart` line 26:

```dart
_position = Offset(0.85, 0.85); // Change default position (0.0-1.0)
```

### Change Button Size
Edit `/lib/widgets/draggable_ai_assistant.dart` lines 138-139:

```dart
final size = _isExpanded ? 180.0 : 70.0;  // Change sizes
```

### Change Colors
Edit `/lib/widgets/draggable_ai_assistant.dart` lines 142-145:

```dart
gradient: const LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0xFF6366F1),  // Change primary color
    Color(0xFF8B5CF6),  // Change secondary color
    Color(0xFFEC4899),  // Change accent color
  ],
)
```

### Change Animation Speed
Edit `/lib/widgets/draggable_ai_assistant.dart` lines 35-36:

```dart
_pulseController = AnimationController(
  duration: const Duration(milliseconds: 2000), // Change speed
  vsync: this,
)..repeat(reverse: true);

_particleController = AnimationController(
  duration: const Duration(milliseconds: 4000), // Change speed
  vsync: this,
)..repeat();
```

## Step 6: Add Permissions (Required)

### Android (`android/app/src/main/AndroidManifest.xml`)
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Add these permissions -->
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
    
    <application
        android:label="FLAIRE"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        ...
    </application>
</manifest>
```

### iOS (`ios/Runner/Info.plist`)
```xml
<dict>
    <!-- Add these keys -->
    <key>NSMicrophoneUsageDescription</key>
    <string>We need microphone access for voice input</string>
    
    <key>NSSpeechRecognitionUsageDescription</key>
    <string>We need speech recognition for voice commands</string>
    
    <key>NSPhotoLibraryAddUsageDescription</key>
    <string>We need photo library access to save generated images/videos</string>
    
    <!-- Existing keys... -->
</dict>
```

## Step 7: Environment Variables

Create a `.env` file in the project root (if using flutter_dotenv):

```env
OPENAI_API_KEY=your_openai_api_key_here
HUGGINGFACE_API_KEY=your_huggingface_api_key_here
YOUTUBE_API_KEY=your_youtube_api_key_here
GMAIL_API_KEY=your_gmail_api_key_here
MAPS_API_KEY=your_google_maps_api_key_here
```

Or pass them at compile time:

```bash
flutter run --dart-define=OPENAI_API_KEY=your_key_here
```

## Step 8: Test Checklist

- [ ] Draggable button appears on screen
- [ ] Button can be dragged to any position
- [ ] Position saves after app restart
- [ ] Button opens chat screen on tap
- [ ] Voice input works (microphone icon)
- [ ] Text-to-speech works (speaker icon)
- [ ] Messages are copyable
- [ ] Conversations can be shared
- [ ] Chat history saves and loads
- [ ] Search works in history drawer
- [ ] Web search integration works
- [ ] Background task indicator appears
- [ ] All animations are smooth
- [ ] No errors in console

## Troubleshooting

### Button doesn't appear
- Make sure you wrapped your content in a `Stack`
- Check that the import is correct: `import '../widgets/draggable_ai_assistant.dart';`

### Voice input not working
- Grant microphone permission in device settings
- Check that `speech_to_text` package is installed: `flutter pub get`
- On iOS, check Info.plist has the microphone usage description

### Position not saving
- Check that `shared_preferences` package is installed
- Clear app data and try again
- Check console for errors

### Chat screen crashes
- Make sure all dependencies are installed: `flutter pub get`
- Check that all import paths are correct
- Verify SQLite database initializes properly

### Web search not working
- Check internet connection
- DuckDuckGo API is free and doesn't require a key
- Check console for network errors

## Need Help?

Check the comprehensive documentation:
- `PREMIUM_AI_CHATBOT_COMPLETE.md` - Full implementation details
- `ENTERPRISE_AI_CHATBOT_IMPLEMENTATION.md` - Architecture overview
- `QUICK_INTEGRATION_GUIDE.md` - Step-by-step setup

---

**You're all set!** 🎉 Enjoy your enterprise-grade AI chatbot!
