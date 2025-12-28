# 🚀 UPDATED: Modern Firebase Deployment Guide

**Date:** December 27, 2025  
**Status:** Firebase has deprecated `functions:config()` - Using `.env` files instead

---

## ⚠️ Important Notice

Firebase is deprecating the `functions:config()` API (shuts down March 2026).  
**New method:** Use `.env` files in the `functions` directory.

---

## 🎯 Quick Deployment (5 Minutes)

### Step 1: Check if YouTube API Key Already Set

Your project likely already has the API key in `.env` file:

```bash
# Navigate to project
cd /home/kali/Desktop/FLAIREmmmm

# Check if .env exists
cat .env 2>/dev/null | grep YOUTUBE

# Or check functions/.env
cat functions/.env 2>/dev/null | grep YOUTUBE
```

---

### Step 2: Get Your YouTube API Key (if not set)

**Option A: Check Your Existing .env File**
```bash
# Check root .env
cat .env

# Should show something like:
# YOUTUBE_API_KEY=AIzaSyC...
```

**Option B: Get New Key from Google Cloud**

1. Go to: https://console.cloud.google.com/apis/credentials
2. Select your project (or create new)
3. Click **"Create Credentials" → "API Key"**
4. Copy the key (starts with `AIzaSy...`)
5. (Optional) Click "Restrict Key" → Select "YouTube Data API v3"

---

### Step 3: Set Up Functions Environment Variables

**Create or update `functions/.env` file:**

```bash
# Navigate to functions directory
cd functions

# Create .env file (if doesn't exist)
cat > .env << 'EOF'
# YouTube Data API v3
YOUTUBE_API_KEY=YOUR_YOUTUBE_KEY_HERE

# Optional: Brave Search API
BRAVE_API_KEY=YOUR_BRAVE_KEY_HERE

# Optional: Other API keys
GEMINI_API_KEY=YOUR_GEMINI_KEY_HERE
OPENAI_API_KEY=YOUR_OPENAI_KEY_HERE
EOF

# Replace placeholders with your actual keys
nano .env  # or use your preferred editor
```

**Security Note:** Make sure `.env` is in `.gitignore`!

```bash
# Check if .env is ignored
grep -q "\.env" ../.gitignore && echo "✅ .env is gitignored" || echo "⚠️ Add .env to .gitignore"
```

---

### Step 4: Update Cloud Functions Code (if needed)

Your functions should use:

```javascript
// ✅ NEW WAY (Recommended)
import { defineString } from 'firebase-functions/params';

const youtubeApiKey = defineString('YOUTUBE_API_KEY');

export const analyzeVideo = onCall((request) => {
  const apiKey = youtubeApiKey.value();
  // Use apiKey...
});
```

**OR** using environment variables directly:

```javascript
// ✅ ALSO WORKS
const youtubeApiKey = process.env.YOUTUBE_API_KEY;
```

---

### Step 5: Deploy Functions

```bash
# Navigate back to project root
cd /home/kali/Desktop/FLAIREmmmm

# Deploy functions with environment variables
firebase deploy --only functions

# Or deploy specific function
firebase deploy --only functions:analyzeYouTubeVideo
```

**Expected Output:**
```
✔  functions: Finished running predeploy script.
i  functions: preparing codebase functions for deployment
i  functions: ensuring required API cloudfunctions.googleapis.com is enabled...
i  functions: ensuring required API cloudbuild.googleapis.com is enabled...
✔  functions: required API cloudfunctions.googleapis.com is enabled
✔  functions: required API cloudbuild.googleapis.com is enabled

✔  Deploy complete!
```

---

### Step 6: Verify Deployment

```bash
# Check functions are deployed
firebase functions:list

# View recent logs
firebase functions:log --limit 20

# Test a function (if you have callable functions)
# Will show in logs when called from app
```

---

## 🔥 Quick Setup Script (Automated)

Save this as `setup_youtube_api.sh`:

```bash
#!/bin/bash

echo "🚀 Setting up YouTube API for Firebase Functions"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Check if in project root
if [ ! -f "firebase.json" ]; then
    echo -e "${RED}❌ Error: Not in project root (firebase.json not found)${NC}"
    exit 1
fi

# Check if functions directory exists
if [ ! -d "functions" ]; then
    echo -e "${RED}❌ Error: functions directory not found${NC}"
    exit 1
fi

# Check current .env
echo "📋 Checking current configuration..."
if [ -f ".env" ]; then
    echo -e "${GREEN}✅ Found .env in root${NC}"
    if grep -q "YOUTUBE_API_KEY" .env; then
        CURRENT_KEY=$(grep "YOUTUBE_API_KEY" .env | cut -d'=' -f2)
        echo -e "${GREEN}✅ YouTube API key already set: ${CURRENT_KEY:0:20}...${NC}"
        read -p "Do you want to update it? (y/n): " UPDATE
        if [ "$UPDATE" != "y" ] && [ "$UPDATE" != "Y" ]; then
            echo "Keeping current key."
            exit 0
        fi
    fi
fi

# Prompt for new key
echo ""
read -p "🔑 Enter your YouTube Data API v3 key: " YOUTUBE_KEY

if [ -z "$YOUTUBE_KEY" ]; then
    echo -e "${RED}❌ YouTube API key is required!${NC}"
    echo ""
    echo "Get your key from:"
    echo "https://console.cloud.google.com/apis/credentials"
    exit 1
fi

# Update root .env
echo ""
echo "📝 Updating .env file..."
if grep -q "YOUTUBE_API_KEY" .env 2>/dev/null; then
    # Replace existing
    sed -i "s/YOUTUBE_API_KEY=.*/YOUTUBE_API_KEY=$YOUTUBE_KEY/" .env
    echo -e "${GREEN}✅ Updated YOUTUBE_API_KEY in .env${NC}"
else
    # Add new
    echo "YOUTUBE_API_KEY=$YOUTUBE_KEY" >> .env
    echo -e "${GREEN}✅ Added YOUTUBE_API_KEY to .env${NC}"
fi

# Copy to functions/.env if functions directory exists
if [ -d "functions" ]; then
    if grep -q "YOUTUBE_API_KEY" functions/.env 2>/dev/null; then
        sed -i "s/YOUTUBE_API_KEY=.*/YOUTUBE_API_KEY=$YOUTUBE_KEY/" functions/.env
    else
        echo "YOUTUBE_API_KEY=$YOUTUBE_KEY" >> functions/.env
    fi
    echo -e "${GREEN}✅ Updated functions/.env${NC}"
fi

# Check .gitignore
echo ""
echo "🔒 Checking .gitignore..."
if grep -q "^\.env$" .gitignore 2>/dev/null; then
    echo -e "${GREEN}✅ .env is gitignored${NC}"
else
    echo ".env" >> .gitignore
    echo "functions/.env" >> .gitignore
    echo -e "${YELLOW}⚠️  Added .env to .gitignore (important for security!)${NC}"
fi

echo ""
echo -e "${GREEN}================================================${NC}"
echo -e "${GREEN}✅ Configuration Complete!${NC}"
echo -e "${GREEN}================================================${NC}"
echo ""
echo "Next steps:"
echo "1. Deploy functions: firebase deploy --only functions"
echo "2. Test YouTube features in your app"
echo "3. Check logs: firebase functions:log"
echo ""
echo "⚠️  IMPORTANT: Never commit .env files to git!"
```

**Make it executable and run:**

```bash
chmod +x setup_youtube_api.sh
./setup_youtube_api.sh
```

---

## 🧪 Test Your Setup

### Test 1: Check Environment Variable in Functions

If you have a test function, add logging:

```javascript
export const testYouTubeKey = onRequest((req, res) => {
  const key = process.env.YOUTUBE_API_KEY;
  
  if (key) {
    res.send(`✅ YouTube API Key is set (${key.substring(0, 10)}...)`);
  } else {
    res.send('❌ YouTube API Key is NOT set');
  }
});
```

Deploy and test:
```bash
firebase deploy --only functions:testYouTubeKey
# Visit the function URL shown after deployment
```

### Test 2: Test YouTube API Directly

```bash
# Replace YOUR_KEY with your actual key
curl "https://www.googleapis.com/youtube/v3/search?part=snippet&q=test&key=YOUR_KEY" | jq

# Should return JSON with video results
```

### Test 3: Test in Your App

1. Open your Flutter app
2. Go to AI Tutor
3. Paste a YouTube URL
4. Should analyze successfully!

---

## 🐛 Troubleshooting

### Issue: "API key not set" in functions

**Solution 1:** Check `.env` file exists in functions directory
```bash
ls -la functions/.env
cat functions/.env | grep YOUTUBE
```

**Solution 2:** Redeploy functions
```bash
firebase deploy --only functions --force
```

**Solution 3:** Check logs for actual error
```bash
firebase functions:log --limit 50
```

### Issue: "API key invalid" or "403 Forbidden"

**Solution 1:** Verify key is correct
```bash
# Test key directly
curl "https://www.googleapis.com/youtube/v3/search?part=snippet&q=test&key=YOUR_KEY"
```

**Solution 2:** Check API is enabled in Google Cloud Console
- Go to: https://console.cloud.google.com/apis/library
- Search: "YouTube Data API v3"
- Should show "API enabled"

**Solution 3:** Check API restrictions
- Go to: https://console.cloud.google.com/apis/credentials
- Click your API key
- Check "Application restrictions" → Should allow your domain/IP
- Check "API restrictions" → Should include "YouTube Data API v3"

### Issue: "Quota exceeded"

YouTube Data API has free quota: **10,000 units/day**

Each API call costs:
- Search: 100 units
- Video details: 1 unit
- Captions: 50 units

**Solution:** Wait until quota resets (midnight Pacific Time) or upgrade quota.

---

## 📊 Current Status

Based on your Firebase configuration check:

```bash
# You ran this and got empty {}
firebase functions:config:get
# Result: {}
```

This means:
- ✅ No old config to migrate
- ✅ You're ready to use the new `.env` method
- ✅ Just need to set up `.env` files

---

## ✅ Complete Deployment Checklist

- [ ] Get YouTube Data API v3 key from Google Cloud Console
- [ ] Create or update `.env` file in project root
- [ ] Create or update `functions/.env` file
- [ ] Verify `.env` is in `.gitignore`
- [ ] Deploy functions: `firebase deploy --only functions`
- [ ] Test YouTube URL in app
- [ ] Check logs: `firebase functions:log`
- [ ] Verify analysis works
- [ ] Test YouTube search feature
- [ ] Test image generation (unrelated to YouTube key)
- [ ] Test context panel toggle
- [ ] Commit code changes (NOT .env files!)

---

## 🎉 Ready to Go!

Your code is already fixed and production-ready!  

**Just need to:**
1. Set up `.env` file with YouTube API key (5 minutes)
2. Deploy functions (5 minutes)
3. Test everything (10 minutes)

**Total time:** 20 minutes to full production deployment! 🚀

---

**Questions?** Check the troubleshooting section or Firebase logs.

**Let's finish this!** 💪
