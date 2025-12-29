# ⚡ FIX YOUTUBE 400 ERROR - INVALID API KEY

## 🔴 PROBLEM IDENTIFIED

**Error:** YouTube search returns `400 Bad Request`  
**Root Cause:** Invalid YouTube API key in `.env` files

## 🔍 DIAGNOSIS

The current YouTube API key in your `.env` files is **INVALID**:

```env
# ❌ CURRENT (INVALID)
YOUTUBE_API_KEY=AQ.Ab8RN6IKlIazI4v6cHZTTnykuxBenaQ1t3_jSNChlSibIsLmGA
```

**Why it's invalid:**
- YouTube API keys start with `AIza`
- Are exactly 39 characters long
- Your key starts with `AQ.` (different service)

**Valid YouTube API key format:**
```env
# ✅ CORRECT FORMAT
YOUTUBE_API_KEY=AIzaSyA1b2C3d4E5f6G7h8I9j0K1l2M3n4O5p6Q
```

## ✅ SOLUTION - GET VALID YOUTUBE API KEY

### Step 1: Go to Google Cloud Console
1. Visit: https://console.cloud.google.com/
2. Sign in with your Google account
3. Select or create a project

### Step 2: Enable YouTube Data API v3
1. Go to **APIs & Services** > **Library**
2. Search for "YouTube Data API v3"
3. Click on it
4. Click **"ENABLE"** button

### Step 3: Create API Key
1. Go to **APIs & Services** > **Credentials**
2. Click **"+ CREATE CREDENTIALS"** > **"API Key"**
3. Copy the generated key (starts with `AIza`, 39 chars)
4. **IMPORTANT:** Click **"Restrict Key"** for security:
   - Application restrictions: None (or HTTP referrers if web-only)
   - API restrictions: Restrict key > Select "YouTube Data API v3"
   - Click **"SAVE"**

### Step 4: Update Your `.env` Files

**File 1:** `/home/kali/Desktop/FLAIREmmmm/.env.development`

```env
# Replace line 153 with your new key:
YOUTUBE_API_KEY=AIzaSy_YOUR_ACTUAL_KEY_HERE_39_CHARACTERS
```

**File 2:** `/home/kali/Desktop/FLAIREmmmm/functions/.env`

```env
# Replace line 42 with your new key:
YOUTUBE_API_KEY=AIzaSy_YOUR_ACTUAL_KEY_HERE_39_CHARACTERS
```

### Step 5: Restart Your App

```bash
# Stop the app (Ctrl+C in terminal)
# Then restart:
flutter run
```

Or use **Hot Restart** in VS Code: `Shift+Cmd+F5` (Mac) / `Shift+Ctrl+F5` (Windows/Linux)

## 📊 YOUTUBE API QUOTA

**Free Tier:** 10,000 quota units/day (completely FREE!)

**Search Operation Cost:** 100 units per search

**Daily Limit:** 100 searches/day (more than enough for most use cases)

**Cost:** $0.00 (FREE!)

## 🔐 SECURITY RECOMMENDATIONS

### 1. Restrict Your API Key
- **Never** use unrestricted keys
- Always set API restrictions to "YouTube Data API v3 only"
- Consider HTTP referrer restrictions for web apps

### 2. Add to `.gitignore`
Your `.env` files should already be in `.gitignore`:

```gitignore
# .gitignore
.env*
!.env.example
```

### 3. Use Environment Variables in Production
For production deployments:
- Use Firebase Functions environment config
- Never commit API keys to version control
- Rotate keys regularly

## 🧪 VERIFICATION

After updating the API key, test YouTube search:

```bash
# 1. Launch app
flutter run

# 2. In AI Tutor chat:
# Type: "search youtube for python tutorial"

# 3. Expected result:
# ✅ Found X educational videos about "python tutorial"
# [Video thumbnails displayed]

# 4. If still error 400:
# Check key format: starts with AIza, 39 chars
# Verify YouTube Data API v3 is enabled
# Wait 1-2 minutes for API activation
```

## 🚨 COMMON ISSUES

### Issue 1: Still Getting 400 After Key Update
**Solution:**
1. Verify key format: `AIza...` (39 chars)
2. Check API is enabled in Google Cloud Console
3. Wait 1-2 minutes for propagation
4. Hot restart app (not just hot reload)

### Issue 2: "API Key Not Valid" Error
**Solution:**
1. Make sure API restrictions include "YouTube Data API v3"
2. Remove any IP address restrictions
3. Try creating a new unrestricted key for testing

### Issue 3: "Quota Exceeded"
**Solution:**
1. Check quota usage: https://console.cloud.google.com/apis/api/youtube.googleapis.com/quotas
2. Request quota increase (usually approved instantly for free tier)
3. Or wait until quota resets (daily at midnight Pacific Time)

## 🎯 QUICK FIX COMMANDS

```bash
# 1. Open .env.development
code /home/kali/Desktop/FLAIREmmmm/.env.development

# 2. Find line 153 and replace with:
YOUTUBE_API_KEY=AIzaSy_YOUR_NEW_KEY_HERE

# 3. Open functions/.env
code /home/kali/Desktop/FLAIREmmmm/functions/.env

# 4. Find line 42 and replace with:
YOUTUBE_API_KEY=AIzaSy_YOUR_NEW_KEY_HERE

# 5. Hot restart app
# Press Shift+Cmd+F5 in VS Code
```

## 📝 CODE CONTEXT

**Where the error occurs:**
- File: `lib/services/premium_ai_service.dart`
- Line: 575 (API call)
- Method: `searchYouTubeSmart()`

**API Call:**
```dart
final response = await _youtubeDio.get(
  '/search',
  queryParameters: {
    'part': 'snippet',
    'q': optimizedQuery,
    'type': 'video',
    'maxResults': maxResults * 2,
    'key': AIConfig.youtubeAPIKey,  // ← 400 error here
    // ... other params
  },
);
```

**API Key Source:**
- File: `lib/config/ai_config.dart`
- Line: 106-109
- Reads from `.env` file:

```dart
static String get youtubeAPIKey =>
    const String.fromEnvironment('YOUTUBE_API_KEY').isNotEmpty
        ? const String.fromEnvironment('YOUTUBE_API_KEY')
        : dotenv.env['YOUTUBE_API_KEY'] ?? '';
```

## ✅ SUCCESS CRITERIA

After fixing, you should see:

```
🔍 Smart YouTube search: python tutorial
✅ Found 5 highly relevant educational videos
📺 I found 5 educational videos about "python tutorial"
```

**In the chat:**
- User message: "Search YouTube for: [query]"
- 5 video cards with thumbnails
- Clickable play buttons
- Video titles and channel names

---

**Status:** 🔴 Awaiting API key update  
**Priority:** HIGH  
**Estimated Fix Time:** 5-10 minutes  
**Next Step:** Get valid YouTube API key from Google Cloud Console
