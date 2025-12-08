# 🚀 Complete CLI-Only Deployment Guide

**FLAIRE Podcast System - Zero Manual Intervention Deployment**

## 📋 Overview

This guide provides **100% automated deployment** using CLI tools only - **NO Firebase Console manual work required!**

All scripts are located in: `/home/kali/Desktop/FLAIREmm/`

---

## ✅ Prerequisites Checklist

Before running deployment scripts, ensure you have:

- [x] **Firebase CLI** installed (`npm install -g firebase-tools`)
- [x] **Flutter SDK** installed (for app testing)
- [ ] **Google Cloud SDK** (for gsutil - needed for music/CORS)
- [ ] **Firebase project** created (maxx-a1e63)
- [ ] **API keys** obtained (Gemini + ElevenLabs)

---

## 🎯 Quick Start - All-in-One Deployment

### Option 1: Complete Automated Deployment (RECOMMENDED)

Run the master deployment script that handles everything:

```bash
cd /home/kali/Desktop/FLAIREmm
./deploy-complete.sh
```

**What it does:**
- ✅ Deploys Firestore indexes (6 indexes)
- ✅ Deploys Firestore security rules (8 collections)
- ✅ Deploys Storage security rules
- ⚠️  Uploads music files (requires gsutil)
- ⚠️  Configures CORS (requires gsutil)
- ℹ️  Checks API key configuration
- 📊 Provides deployment summary

---

## 🔧 Step-by-Step Deployment

If you prefer granular control, run scripts individually:

### Step 1: Firebase Backend

```bash
cd /home/kali/Desktop/FLAIREmm

# Deploy indexes and rules
firebase deploy --only firestore:indexes --non-interactive
firebase deploy --only firestore:rules --non-interactive
firebase deploy --only storage --non-interactive
```

**Expected output:**
```
✔  Deploy complete!

Firestore indexes deployed (6 indexes)
Firestore rules deployed
Storage rules deployed
```

---

### Step 2: Install Google Cloud SDK (for music/CORS)

**Only needed if gsutil is not installed**

#### For Debian/Ubuntu (Kali Linux):

```bash
# Add repository
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | \
  sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list

# Add GPG key
curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | \
  sudo apt-key --keyring /usr/share/keyrings/cloud.google.gpg add -

# Install
sudo apt-get update && sudo apt-get install google-cloud-sdk

# Verify installation
gsutil --version
```

#### Authenticate:

```bash
# Login to Google Cloud
gcloud auth login

# Set project
gcloud config set project maxx-a1e63

# Verify
gcloud config list
```

---

### Step 3: Upload Music Files

```bash
cd /home/kali/Desktop/FLAIREmm
./upload-music-cli.sh
```

**What it uploads:**
- `professional/track1.mp3` (440 Hz, 2.8MB)
- `casual/track1.mp3` (523 Hz, 2.8MB)
- `energetic/track1.mp3` (659 Hz, 2.8MB)
- `calm/track1.mp3` (349 Hz, 2.8MB)
- `educational/track1.mp3` (392 Hz, 2.8MB)
- `storytelling/track1.mp3` (494 Hz, 2.8MB)
- `conversational/track1.mp3` (587 Hz, 2.8MB)

**Expected output:**
```
✅ Uploaded: 7 files
❌ Failed: 0 files
```

**Verification:**
```bash
gsutil ls -r gs://maxx-a1e63.appspot.com/music/
```

---

### Step 4: Configure CORS

```bash
cd /home/kali/Desktop/FLAIREmm
./configure-cors-cli.sh
```

**What it does:**
- Applies CORS configuration from `cors.json`
- Allows audio streaming from any origin
- Enables proper HTTP headers for audio playback

**Expected output:**
```
✅ CORS configured successfully
```

**Verification:**
```bash
gsutil cors get gs://maxx-a1e63.appspot.com
```

---

### Step 5: Configure API Keys

```bash
cd /home/kali/Desktop/FLAIREmm
./setup-api-keys.sh
```

**Interactive prompts:**
```
🤖 Google Gemini API Key
   Get your key at: https://aistudio.google.com/app/apikey
   Enter API key: [paste your key]

🎙️  ElevenLabs API Key
   Get your key at: https://elevenlabs.io/app/settings/api-keys
   Enter API key: [paste your key]
```

**Creates:**
```
/home/kali/Desktop/FLAIREmm/.env
```

**Content:**
```env
GEMINI_API_KEY=your_actual_gemini_key
ELEVENLABS_API_KEY=your_actual_elevenlabs_key
```

---

## 🧪 Testing & Verification

### 1. Check Firestore Indexes

```bash
# Via CLI
firebase firestore:indexes list

# Expected output:
# ✔  6 indexes found
```

**OR view in browser:**
```bash
xdg-open https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes
```

---

### 2. Check Storage Files

```bash
# List all music files
gsutil ls -lh gs://maxx-a1e63.appspot.com/music/**

# Expected output:
# 2.8M  professional/track1.mp3
# 2.8M  casual/track1.mp3
# 2.8M  energetic/track1.mp3
# ...
```

---

### 3. Test CORS

```bash
# Get current CORS config
gsutil cors get gs://maxx-a1e63.appspot.com

# Expected output (JSON with origin: ["*"])
```

---

### 4. Run Flutter App

```bash
cd /home/kali/Desktop/FLAIREmm

# Check for errors
flutter doctor

# Run on connected device/emulator
flutter run

# Or run on Chrome (web)
flutter run -d chrome
```

---

### 5. Generate Test Podcast

**In the app:**
1. Navigate to **Podcast Generator**
2. Upload a test document (PDF/text)
3. Select mood: "Professional"
4. Click **Generate Podcast**
5. Verify:
   - ✅ AI generates script (Gemini API working)
   - ✅ Voice synthesis (ElevenLabs API working)
   - ✅ Background music plays (Storage + CORS working)
   - ✅ Saved to library (Firestore working)

---

## 📊 Deployment Status Check

```bash
cd /home/kali/Desktop/FLAIREmm

# Check all services at once
cat << 'EOF' | bash
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  FLAIRE Deployment Status"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Firebase auth
echo -n "Firebase Login: "
firebase projects:list &>/dev/null && echo "✅" || echo "❌"

# Project
echo -n "Active Project: "
firebase use 2>&1 | grep "maxx-a1e63" &>/dev/null && echo "✅ maxx-a1e63" || echo "❌"

# Indexes
echo -n "Firestore Indexes: "
firebase firestore:indexes list 2>&1 | grep -q "indexes found" && echo "✅" || echo "❌"

# gsutil
echo -n "gsutil Installed: "
command -v gsutil &>/dev/null && echo "✅" || echo "❌ (needed for music/CORS)"

# Music files
echo -n "Music Files: "
[ -f "assets/music/professional/track1.mp3" ] && echo "✅ (7 files ready)" || echo "❌"

# .env file
echo -n "API Keys (.env): "
[ -f ".env" ] && grep -q "GEMINI_API_KEY=" .env && echo "✅" || echo "❌"

echo ""
EOF
```

---

## 🛠️ Troubleshooting

### Issue: `firebase: command not found`

**Solution:**
```bash
npm install -g firebase-tools
firebase login
```

---

### Issue: `gsutil: command not found`

**Solution:**
```bash
# Install Google Cloud SDK (see Step 2 above)
# Then authenticate
gcloud auth login
gcloud config set project maxx-a1e63
```

---

### Issue: `Permission denied (gsutil)`

**Solution:**
```bash
# Re-authenticate
gcloud auth application-default login

# Or use service account
gcloud auth activate-service-account --key-file=service-account-key.json
```

---

### Issue: Music upload fails

**Check:**
1. Files exist: `ls -lh assets/music/*/track1.mp3`
2. Authenticated: `gcloud auth list`
3. Project set: `gcloud config list`

**Manual upload (fallback):**
```bash
gsutil -m cp -r assets/music/* gs://maxx-a1e63.appspot.com/music/
```

---

### Issue: CORS not working

**Symptoms:**
- Audio files won't play in app
- CORS errors in browser console

**Fix:**
```bash
# Reapply CORS config
cd /home/kali/Desktop/FLAIREmm
gsutil cors set cors.json gs://maxx-a1e63.appspot.com

# Verify
gsutil cors get gs://maxx-a1e63.appspot.com
```

---

### Issue: API keys not working

**Check:**
1. `.env` file exists: `cat .env`
2. Keys are not empty
3. Keys are valid (test at API provider websites)

**Fix:**
```bash
# Reconfigure
./setup-api-keys.sh

# Or edit manually
nano .env
```

---

## 📁 Script Reference

All scripts in `/home/kali/Desktop/FLAIREmm/`:

| Script | Purpose | Requires gsutil? |
|--------|---------|------------------|
| `deploy-complete.sh` | All-in-one deployment | Optional* |
| `upload-music-cli.sh` | Upload 7 music files | **Yes** |
| `configure-cors-cli.sh` | Set CORS for audio | **Yes** |
| `setup-api-keys.sh` | Configure API keys | No |

*\*gsutil optional but recommended for 100% automation*

---

## 🎯 Deployment Checklist

Use this to track progress:

### Backend Deployment
- [ ] Firebase CLI installed
- [ ] Logged into Firebase (`firebase login`)
- [ ] Project selected (`firebase use maxx-a1e63`)
- [ ] Firestore indexes deployed (6 indexes)
- [ ] Firestore rules deployed (8 collections)
- [ ] Storage rules deployed

### Music & Storage
- [ ] Google Cloud SDK installed
- [ ] Authenticated with gcloud
- [ ] 7 music files uploaded
- [ ] CORS configured
- [ ] Files verified in storage

### Configuration
- [ ] `.env` file created
- [ ] Gemini API key added
- [ ] ElevenLabs API key added
- [ ] `.env` in `.gitignore`

### Testing
- [ ] Flutter app runs
- [ ] Can generate podcast
- [ ] Background music plays
- [ ] Audio playback works
- [ ] Podcasts save to library

### Monitoring (Optional)
- [ ] Crashlytics enabled
- [ ] Analytics enabled
- [ ] Error logs monitored

---

## 🚀 Production Build

After successful testing:

```bash
cd /home/kali/Desktop/FLAIREmm

# Android
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk

# iOS (requires macOS)
flutter build ios --release

# Web
flutter build web --release
# Output: build/web/
```

---

## 📱 Enable Monitoring (Optional)

**Note:** These require Firebase Console (no CLI alternative)

### Enable Crashlytics:
1. Open: https://console.firebase.google.com/project/maxx-a1e63/crashlytics
2. Click "Enable Crashlytics"
3. Follow setup wizard

### Enable Analytics:
1. Open: https://console.firebase.google.com/project/maxx-a1e63/analytics
2. Click "Enable Analytics"
3. Accept terms

---

## 📊 Deployment Timeline

**Estimated times:**

| Task | Time | Requires Interaction |
|------|------|---------------------|
| Firebase indexes/rules | 2-3 min | No |
| Install Google Cloud SDK | 5-10 min | Yes (first time) |
| Authenticate gcloud | 1-2 min | Yes (browser auth) |
| Upload music files | 1-2 min | No |
| Configure CORS | 30 sec | No |
| Setup API keys | 1 min | Yes (paste keys) |
| Test app | 5-10 min | Yes (manual testing) |
| **TOTAL** | **15-30 min** | Minimal |

---

## 🎉 Success Indicators

**You're fully deployed when:**

✅ All scripts complete without errors  
✅ `firebase firestore:indexes list` shows 6 indexes  
✅ `gsutil ls gs://maxx-a1e63.appspot.com/music/**` shows 7 files  
✅ App generates podcasts with background music  
✅ No CORS errors in browser console  
✅ Podcasts saved to Firestore library  
✅ Error monitoring active (optional)

---

## 📞 Support

**If you encounter issues:**

1. **Check logs:**
   ```bash
   firebase deploy --debug
   gsutil --debug ls gs://bucket
   ```

2. **Verify configuration:**
   ```bash
   firebase projects:list
   gcloud config list
   cat .env
   ```

3. **Review Firebase Console:**
   - Indexes: https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes
   - Storage: https://console.firebase.google.com/project/maxx-a1e63/storage
   - Logs: https://console.firebase.google.com/project/maxx-a1e63/logs

---

## ✅ Summary

**You now have:**

- ✅ 4 automated deployment scripts
- ✅ Zero manual Firebase Console steps (with gsutil)
- ✅ Complete backend deployment
- ✅ Music file upload automation
- ✅ CORS configuration automation
- ✅ API key setup automation
- ✅ Comprehensive verification tools

**To deploy everything:**

```bash
cd /home/kali/Desktop/FLAIREmm

# Option 1: All at once
./deploy-complete.sh

# Option 2: Step by step
firebase deploy --only firestore:indexes,firestore:rules,storage
./upload-music-cli.sh
./configure-cors-cli.sh
./setup-api-keys.sh
```

**Then test:**
```bash
flutter run
```

---

**🎊 Deployment Complete! Your FLAIRE Podcast System is ready for production.**

---

*Generated: $(date)*  
*Project: maxx-a1e63*  
*Location: /home/kali/Desktop/FLAIREmm*
