# ⚡ YouTube API Key Expired - Quick Fix Guide

## 🔴 Problem Identified
The YouTube API key in your app has **EXPIRED**, causing the 400 Bad Request error when searching for YouTube videos in AI Tutor.

**Error Details:**
```
DioException [bad response]: 400
API key expired. Please renew the API key.
```

## ✅ Solution: Get a New YouTube API Key

### Step 1: Go to Google Cloud Console
Visit: https://console.cloud.google.com/apis/credentials

### Step 2: Select Your Project
Project Name: `maxx-a1e63`

### Step 3: Create New API Key
1. Click **"+ CREATE CREDENTIALS"**
2. Select **"API key"**
3. Copy the new API key immediately

### Step 4: Enable YouTube Data API v3 (if not enabled)
1. Go to: https://console.cloud.google.com/apis/library
2. Search for: **"YouTube Data API v3"**
3. Click **"Enable"**

### Step 5: Update Your Configuration Files

**File 1:** `.env.development` (Line 153)
```bash
YOUTUBE_API_KEY=YOUR_NEW_YOUTUBE_API_KEY_HERE
```

**File 2:** `functions/.env` (Line 42)
```bash
YOUTUBE_API_KEY=YOUR_NEW_YOUTUBE_API_KEY_HERE
```

⚠️ **IMPORTANT:** Replace `YOUR_NEW_YOUTUBE_API_KEY_HERE` with your actual API key from Google Cloud Console.

### Step 6: Restart Your App
```bash
# Hot restart won't work - full restart required
flutter run
```

## 📋 Test the Fix

After updating the API key and restarting:

1. Open AI Tutor
2. Try searching for a YouTube video (e.g., "physics tutorial")
3. Verify you see search results without the 400 error

## 🔍 Verify API Key Works

You can test the new API key directly:
```bash
curl "https://www.googleapis.com/youtube/v3/search?part=snippet&q=physics&type=video&maxResults=1&key=YOUR_NEW_API_KEY_HERE"
```

Should return video results, not an error.

## 📊 What Was Fixed

### Root Cause
- **Expired YouTube API key** from Google Cloud Console
- API keys can expire due to:
  - Manual expiration date set
  - Security policy
  - Project billing issues
  - Quota exceeded

### Files Updated
1. `.env.development` - Flutter app configuration
2. `functions/.env` - Cloud Functions configuration

### Why Both Files?
- **Flutter app** uses YouTube API for:
  - AI Tutor video search
  - Video analysis and transcript extraction
  
- **Cloud Functions** may use YouTube API for:
  - Backend processing (if applicable)

## 🔐 API Key Best Practices

1. **Restrict API Key** (Recommended)
   - In Google Cloud Console → API Keys
   - Add "Application restrictions" (Android/iOS app)
   - Add "API restrictions" (only YouTube Data API v3)

2. **Set Usage Quotas**
   - Monitor daily quota usage
   - Set alerts at 80% usage
   - Default: 10,000 units/day (free tier)

3. **Never Commit API Keys**
   - Already handled: `.env` files in `.gitignore`
   - Use environment variables in production

## 📱 After Fix Verification Checklist

- [ ] New API key obtained from Google Cloud Console
- [ ] `.env.development` updated (line 153)
- [ ] `functions/.env` updated (line 42)
- [ ] App restarted (full restart, not hot reload)
- [ ] AI Tutor → YouTube search tested
- [ ] No 400 error appears
- [ ] Video search results display correctly

## 🎬 Features Now Working

Once the API key is updated:

✅ **AI Tutor YouTube Search**
- Search for educational videos
- Get video suggestions
- Analyze video content

✅ **YouTube Study Materials**
- Import YouTube videos to Study section
- Extract transcripts
- Generate flashcards and exams from videos

## 💡 Related Information

**YouTube API Configuration:**
- Location: `lib/config/ai_config.dart` (lines 106-110)
- Loading: `lib/main.dart` (line 42) - loads `.env.development`
- Usage: `lib/services/premium_ai_service.dart` (YouTube search)

**API Quota Management:**
- YouTube Data API v3 uses a quota system
- Each search costs ~100 units
- Free tier: 10,000 units/day = ~100 searches/day
- Monitor usage: https://console.cloud.google.com/apis/api/youtube.googleapis.com/quotas

## 🚀 Next Steps After Fix

1. **Test YouTube Search in AI Tutor** ✅
2. **Test YouTube Import in Document Upload** ✅
3. **Verify transcript extraction works** ✅
4. **Check study materials generation** ✅

All features should work once the new API key is in place!

---

**Created:** Dec 2024  
**Issue:** YouTube API 400 Bad Request  
**Root Cause:** Expired API key  
**Solution:** Renew/replace API key in Google Cloud Console
