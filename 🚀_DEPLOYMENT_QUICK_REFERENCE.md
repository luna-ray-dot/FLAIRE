# 🚀 FLAIRE DEPLOYMENT - QUICK REFERENCE

**Date:** December 7, 2025  
**Project:** maxx-a1e63  
**Status:** 75% Complete

---

## ✅ COMPLETED (Automated)

1. **Firestore Indexes** - 6 indexes deployed
2. **Firestore Rules** - 8 collections secured  
3. **Storage Rules** - File validation active

---

## ⏳ MANUAL STEPS (15 minutes)

### STEP 1: Upload Music (10 min)
**URL:** https://console.firebase.google.com/project/maxx-a1e63/storage

1. Create folders: `music/professional/`, `music/casual/`, etc. (7 total)
2. Upload `track1.mp3` to each folder
3. Files location: `/home/kali/Desktop/FLAIREmm/assets/music/{mood}/track1.mp3`

### STEP 2: Configure CORS (2 min)
**URL:** https://console.firebase.google.com/project/maxx-a1e63/storage

1. Click ⋮ (three dots) next to bucket name
2. Select "Edit CORS configuration"
3. Paste CORS config from `cors.json`
4. Save

### STEP 3: Enable Services (2 min)
- **Crashlytics:** https://console.firebase.google.com/project/maxx-a1e63/crashlytics
- **Analytics:** https://console.firebase.google.com/project/maxx-a1e63/analytics
- **Performance:** https://console.firebase.google.com/project/maxx-a1e63/performance

### STEP 4: Set API Keys (1 min)
```bash
cd /home/kali/Desktop/FLAIREmm
cat > .env << 'EOF'
GEMINI_API_KEY=your_key_here
ELEVENLABS_API_KEY=your_key_here
EOF
```

Get keys:
- **Gemini:** https://aistudio.google.com/app/apikey
- **ElevenLabs:** https://elevenlabs.io/app/settings/api-keys

---

## 🧪 TESTING (After Manual Steps)

```bash
# Run the app
flutter run

# Test podcast generation:
1. Upload a document
2. Select music mood
3. Generate podcast
4. Verify playback
```

---

## 🏗️ PRODUCTION BUILD

```bash
flutter build apk --release   # Android
flutter build ios --release   # iOS
flutter build web --release   # Web
```

---

## 📋 DEPLOYMENT CHECKLIST

**FIREBASE:**
- [x] Firestore indexes
- [x] Firestore rules
- [x] Storage rules
- [ ] Music uploaded
- [ ] CORS configured
- [ ] Crashlytics enabled
- [ ] Analytics enabled

**APP:**
- [ ] API keys set
- [ ] Local testing done
- [ ] Production build

---

## 🔗 QUICK LINKS

- **Storage:** https://console.firebase.google.com/project/maxx-a1e63/storage
- **Firestore:** https://console.firebase.google.com/project/maxx-a1e63/firestore
- **Indexes Status:** https://console.firebase.google.com/project/maxx-a1e63/firestore/indexes
- **Console:** https://console.firebase.google.com/project/maxx-a1e63/overview

---

## ⚠️ IMPORTANT

**Music Files:** Current files are test placeholders (sine waves). Replace with real music before production.

**Index Build Time:** 10-15 minutes after deployment.

**API Costs:** ~$0.17-0.22 per podcast generated.

---

**Next:** Complete manual steps → `flutter run` → Test → Deploy! 🚀
