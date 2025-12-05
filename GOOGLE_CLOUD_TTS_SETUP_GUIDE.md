# 🔑 Google Cloud TTS API Setup Guide

## Required for Podcast Voice Generation

Your podcast system uses **Google Cloud Text-to-Speech API** for real AI voices. Follow this guide to set up the API key.

## 📋 Prerequisites

- Google Cloud account (free tier available)
- Credit card for verification (free tier won't charge you)

## 🚀 Step-by-Step Setup

### Step 1: Create Google Cloud Project

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Click **"Select a project"** → **"New Project"**
3. Enter project name: `flaire-podcast` (or your choice)
4. Click **"Create"**
5. Wait for project creation (takes ~30 seconds)

### Step 2: Enable Text-to-Speech API

1. In the Google Cloud Console, go to **APIs & Services** → **Library**
   - Or visit: https://console.cloud.google.com/apis/library
2. Search for: `Text-to-Speech API`
3. Click on **"Cloud Text-to-Speech API"**
4. Click **"Enable"** button
5. Wait for API to enable (~1 minute)

### Step 3: Create API Key

1. Go to **APIs & Services** → **Credentials**
   - Or visit: https://console.cloud.google.com/apis/credentials
2. Click **"+ CREATE CREDENTIALS"** at the top
3. Select **"API key"**
4. Your API key will be created and displayed
5. **IMPORTANT**: Copy the API key immediately
6. Click **"Edit API key"** (pencil icon)

### Step 4: Restrict API Key (Security)

**Recommended for production:**

1. In the **API restrictions** section:
   - Select **"Restrict key"**
   - Check **"Cloud Text-to-Speech API"**
2. In the **Application restrictions** section:
   - For mobile app: Select **"iOS apps"** or **"Android apps"**
   - Add your bundle IDs
3. Click **"Save"**

**For development:**
- Leave unrestricted (but never commit to git!)

### Step 5: Add to Your App

1. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

2. Open `.env` and add your API keys:
   ```bash
   # MEDIA GENERATION: Google Gemini (Imagen 3 + Veo 3)
   GEMINI_API_KEY=AIzaSy...your_gemini_key_here
   
   # PODCAST TTS: Google Cloud Text-to-Speech (Neural2 Voices)
   GOOGLE_CLOUD_API_KEY=AIzaSy...your_google_cloud_key_here
   ```

3. Save the file

4. **NEVER commit `.env` to git!** (already in `.gitignore`)

### Step 6: Verify Setup

Run your app:
```bash
flutter run
```

Generate a test podcast and check logs:
- ✅ **Success**: `Synthesizing speech... X%`
- ❌ **Error**: `GOOGLE_CLOUD_API_KEY not found in environment`

## 💰 Pricing Information

### Free Tier
- **4 million characters per month** (Standard voices)
- **1 million characters per month** (Neural2/WaveNet voices)
- Resets monthly

### Neural2 Pricing (After Free Tier)
- **$16.00** per 1 million characters
- **$0.016** per 1,000 characters

### Your Podcast Costs
| Podcast Length | Characters | Cost |
|---------------|-----------|------|
| 5 minutes | ~3,750 | $0.06 |
| 10 minutes | ~7,500 | $0.12 |
| 20 minutes | ~15,000 | $0.24 |

**Example**: Generate 66 x 10-minute podcasts per month for FREE!

## 🔒 Security Best Practices

### 1. Never Commit API Keys
```bash
# Already in .gitignore:
.env
.env.local
.env.development
.env.production
```

### 2. Restrict API Key
- Limit to Text-to-Speech API only
- Add application restrictions (iOS/Android bundle IDs)
- Regenerate key if exposed

### 3. Use Environment Variables
```dart
// ✅ Good (current implementation)
final String _googleCloudApiKey = dotenv.env['GOOGLE_CLOUD_API_KEY'] ?? '';

// ❌ Bad (never do this)
final String _googleCloudApiKey = 'AIzaSyXXXXX';
```

### 4. Monitor Usage
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your project
3. Go to **Billing** → **Reports**
4. Monitor Text-to-Speech API usage

### 5. Set Budget Alerts
1. Go to **Billing** → **Budgets & alerts**
2. Click **"Create budget"**
3. Set alert at: $5, $10, $20
4. Add your email for notifications

## 🧪 Testing API Key

### Test 1: Quick Dart Test
Create `test_tts.dart`:
```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  await dotenv.load(fileName: ".env");
  final apiKey = dotenv.env['GOOGLE_CLOUD_API_KEY'];
  
  print('Testing Google Cloud TTS API...');
  print('API Key: ${apiKey?.substring(0, 10)}...');
  
  final response = await http.post(
    Uri.parse('https://texttospeech.googleapis.com/v1/text:synthesize?key=$apiKey'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'input': {'text': 'Hello, this is a test.'},
      'voice': {'languageCode': 'en-US', 'name': 'en-US-Neural2-F'},
      'audioConfig': {'audioEncoding': 'MP3'},
    }),
  );
  
  if (response.statusCode == 200) {
    print('✅ SUCCESS! API key is working.');
    print('Response size: ${response.body.length} bytes');
  } else {
    print('❌ ERROR: ${response.statusCode}');
    print('Message: ${response.body}');
  }
}
```

Run:
```bash
dart test_tts.dart
```

### Test 2: CURL Test
```bash
curl -X POST \
  "https://texttospeech.googleapis.com/v1/text:synthesize?key=YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "input": {"text": "Hello world"},
    "voice": {"languageCode": "en-US", "name": "en-US-Neural2-F"},
    "audioConfig": {"audioEncoding": "MP3"}
  }'
```

Expected output: JSON with `audioContent` field

## ❓ Troubleshooting

### Error: "API key not valid"
**Cause**: Invalid or expired API key  
**Solution**:
1. Check API key is copied correctly
2. No extra spaces or quotes
3. Regenerate key if needed

### Error: "Cloud Text-to-Speech API has not been used"
**Cause**: API not enabled  
**Solution**:
1. Go to [API Library](https://console.cloud.google.com/apis/library)
2. Search "Text-to-Speech"
3. Click **"Enable"**

### Error: "The request is missing a valid API key"
**Cause**: `.env` file not loaded  
**Solution**:
1. Verify `.env` exists in project root
2. Check `pubspec.yaml` has `flutter_dotenv` dependency
3. Verify `main.dart` loads dotenv:
   ```dart
   await dotenv.load(fileName: ".env");
   ```

### Error: "API key not found in environment"
**Cause**: Variable name mismatch  
**Solution**:
1. Check `.env` has: `GOOGLE_CLOUD_API_KEY=...`
2. Not `GOOGLE_CLOUD_TTS_API_KEY` or other variant

### Error: "Quota exceeded"
**Cause**: Exceeded free tier or billing limit  
**Solution**:
1. Check [Quota page](https://console.cloud.google.com/apis/api/texttospeech.googleapis.com/quotas)
2. Wait for quota reset (monthly)
3. Enable billing for higher limits

## 📚 Additional Resources

### Official Documentation
- [Cloud Text-to-Speech Overview](https://cloud.google.com/text-to-speech)
- [Voice List](https://cloud.google.com/text-to-speech/docs/voices)
- [Pricing Calculator](https://cloud.google.com/text-to-speech/pricing)
- [API Reference](https://cloud.google.com/text-to-speech/docs/reference/rest)

### Voice Samples
- [Try Voices Online](https://cloud.google.com/text-to-speech#demo)
- Listen to all Neural2 voices before selecting

### Support
- [Stack Overflow](https://stackoverflow.com/questions/tagged/google-cloud-tts)
- [Google Cloud Support](https://cloud.google.com/support)

## ✅ Setup Checklist

- [ ] Created Google Cloud project
- [ ] Enabled Text-to-Speech API
- [ ] Created API key
- [ ] Restricted API key (production)
- [ ] Added key to `.env` file
- [ ] Verified `.env` not in git
- [ ] Tested API key (curl or dart)
- [ ] Set up billing alerts
- [ ] Generated test podcast
- [ ] Heard real AI voice in output

**Once all checked, you're ready to generate podcasts!** 🎉

---

**Need help?** Check the troubleshooting section or create an issue on GitHub.

**Status**: Setup Guide Complete  
**Last Updated**: December 5, 2024
