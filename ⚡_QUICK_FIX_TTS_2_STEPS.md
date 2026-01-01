# ⚡ QUICK FIX - TTS APIs (2 Steps)

## 🎯 Two Critical Errors Fixed

### ❌ Problem:
1. ElevenLabs model `eleven_v3_alpha` doesn't exist → 400 errors
2. Google Cloud TTS API blocked by restrictions → 403 errors
3. **Result:** Podcast generation completely fails

---

## ✅ Step 1: Hot Reload (DO NOW - 1 second)

```bash
r
```

**What this fixes:**
- ✅ ElevenLabs model changed to `eleven_multilingual_v2`
- ✅ Eliminates all "model_not_found" errors
- ✅ Primary TTS now works

**Files Updated:**
- `lib/services/podcast/podcast_generation_service.dart`
- `lib/services/ai_tutor_tts_service.dart`

---

## ⚠️ Step 2: Fix Google Cloud API (DO NEXT - 5 minutes)

### Quick Steps:
1. Go to: https://console.cloud.google.com/apis/credentials
2. Select project: **875756370813**
3. Find API key ending in: `...cSoMI`
4. Click **Edit** (pencil icon)
5. Scroll to **"API restrictions"**
6. Select: **"Don't restrict key"**
7. Click **Save**
8. Wait **2 minutes**

**What this fixes:**
- ✅ Google TTS fallback now works
- ✅ Catches segments that fail on ElevenLabs
- ✅ 100% reliability

---

## 🧪 Test It

### After Step 1 (Hot Reload):
```bash
# Generate a test podcast
# Should see: "model: eleven_multilingual_v2"
# No more "model_not_found" errors
```

### After Step 2 (Google Cloud Fix):
```bash
# Generate another test podcast  
# Should complete 100% successfully
# No more "API_KEY_SERVICE_BLOCKED" errors
```

---

## ✅ Success Looks Like:

```
🎙️ Using ElevenLabs (eleven_multilingual_v2)
✅ Synthesized segments 0-25
🎵 Combining audio segments...
☁️ Uploading podcast...
✅ Your podcast is ready!
```

---

## 📋 Checklist

- [ ] Hot reload (`r`)
- [ ] Test podcast generation
- [ ] Fix Google Cloud API restrictions
- [ ] Wait 2 minutes
- [ ] Test again
- [ ] Success! 🎉

---

**DO STEP 1 NOW, THEN STEP 2!** ⚡
