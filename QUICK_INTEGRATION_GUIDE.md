# Quick Integration Guide - Premium AI Assistant

## Step 1: Add Floating Button to Dashboard

Find your dashboard screen file (likely `lib/screens/dashboard/dashboard_screen.dart` or `lib/screens/home/home_screen.dart`) and add:

```dart
// Add this import at the top
import '../../widgets/floating_ai_assistant.dart';

// In your Scaffold widget, add these properties:
@override
Widget build(BuildContext context) {
  return Scaffold(
    // ... your existing appBar, body, etc.
    
    floatingActionButton: const FloatingAIAssistant(),
    floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
  );
}
```

---

## Step 2: Configure API Keys

### Option A: Hardcode (Quick Testing)

Edit `lib/config/ai_config.dart` and replace the placeholder keys:

```dart
class AIConfig {
  // Replace these with your actual API keys
  static const String openAIKey = 'sk-YOUR_OPENAI_KEY_HERE';
  static const String huggingFaceKey = 'hf_YOUR_HUGGINGFACE_KEY_HERE';
  static const String youtubeAPIKey = 'YOUR_YOUTUBE_API_KEY_HERE';
  
  // ... rest of the file stays the same
}
```

### Option B: Environment Variables (Production)

Run your app with:

```bash
flutter run \
  --dart-define=OPENAI_API_KEY=sk-your-key \
  --dart-define=HUGGINGFACE_API_KEY=hf-your-key \
  --dart-define=YOUTUBE_API_KEY=your-youtube-key
```

---

## Step 3: Get API Keys

### OpenAI (ChatGPT)
1. Go to: https://platform.openai.com/api-keys
2. Sign up/Login
3. Click "Create new secret key"
4. Copy the key (starts with `sk-`)
5. Cost: ~$0.002 per message (very affordable)

### Hugging Face (Video + Image Generation)
1. Go to: https://huggingface.co/settings/tokens
2. Sign up/Login
3. Click "New token"
4. Select "Read" permission
5. Copy the token (starts with `hf_`)
6. Cost: **FREE** (with rate limits)

### YouTube Data API
1. Go to: https://console.cloud.google.com/
2. Create new project or select existing
3. Enable "YouTube Data API v3"
4. Go to Credentials → Create Credentials → API Key
5. Copy the API key
6. Cost: **FREE** (10,000 queries/day)

---

## Step 4: Add Permissions

### Android (`android/app/src/main/AndroidManifest.xml`)

Add these before `<application>`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
<uses-permission android:name="android.permission.READ_MEDIA_VIDEO"/>
```

### iOS (`ios/Runner/Info.plist`)

Add these inside `<dict>`:

```xml
<key>NSPhotoLibraryAddUsageDescription</key>
<string>FLAIRE needs access to save AI-generated images and videos to your photo library</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>FLAIRE needs access to your photo library to save generated content</string>
```

---

## Step 5: Test the Features

### 1. Chat with AI
- Tap the floating AI button
- Type: "What is machine learning?"
- Press send
- ✅ You should get a ChatGPT response

### 2. Generate Image
- Type: "Generate an image of a sunset over mountains"
- Press send
- ⏳ Wait 30-60 seconds
- ✅ Image appears with download button

### 3. Generate Video
- Type: "Create a video of ocean waves"
- Press send
- ⏳ Wait 2-5 minutes (large model)
- ✅ Video player appears with controls

### 4. Search YouTube
- Type: "Search YouTube for cooking tutorials"
- Press send
- ⏳ Wait 1-2 seconds
- ✅ 5 video cards appear with thumbnails

---

## Troubleshooting

### "No internet connection"
→ Check device internet and API keys are valid

### "API key invalid"
→ Verify your API keys are correctly copied (no extra spaces)

### "Permission denied"
→ Grant storage permissions in device settings

### "Package not found"
→ Run `flutter pub get` to install dependencies

### Button not appearing
→ Check you imported `floating_ai_assistant.dart` correctly

---

## Quick Test Checklist

- [ ] Floating button appears on dashboard
- [ ] Button animates (pulse, shimmer)
- [ ] Button opens chat screen on tap
- [ ] Chat screen has gradient background
- [ ] Can type and send messages
- [ ] ChatGPT responds to questions
- [ ] Image generation works
- [ ] Video generation works
- [ ] YouTube search works
- [ ] Download buttons work
- [ ] No error messages in console

---

## Performance Tips

1. **First Load**: May take 5-10 seconds to initialize AI services
2. **Video Generation**: Can take 2-10 minutes (show progress to users)
3. **Image Generation**: Usually 30-60 seconds
4. **YouTube Search**: Very fast (< 2 seconds)
5. **Chat**: 2-5 seconds per response

---

## That's It! 🚀

Your premium AI assistant is ready to use. The floating button will appear on your dashboard and users can access all 4 AI features instantly!

---

**Need help?** Check `PREMIUM_AI_ASSISTANT_IMPLEMENTATION_SUMMARY.md` for detailed documentation.
