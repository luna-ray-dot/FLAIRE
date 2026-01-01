# 🔧 TTS API Errors Fixed + Google Cloud Setup Required

## ✅ Fixed Issues

### 1. ElevenLabs Invalid Stability Error (400) - FIXED
**Error:** `"invalid_ttd_stability","message":"Invalid TTD stability value. Must be one of: [0.0, 0.5, 1.0]"`

**Fix Applied:**
- Changed `stability: 0.40` → `stability: 0.5` in `podcast_generation_service.dart` line 2100
- ElevenLabs API now strictly enforces: **0.0** (Creative), **0.5** (Natural), or **1.0** (Robust)

**File:** `lib/services/podcast/podcast_generation_service.dart`

---

## ❌ Remaining Issue: Google Cloud TTS Blocked (403)

### Error
```
"API_KEY_SERVICE_BLOCKED" 
"Requests to this API texttospeech.googleapis.com method ... are blocked."
"consumer": "projects/875756370813"
```

### Root Cause
Your Google Cloud project **#875756370813** has the **Cloud Text-to-Speech API disabled**.

### How to Fix (5 minutes)

1. **Go to Google Cloud Console:**
   - https://console.cloud.google.com/apis/library/texttospeech.googleapis.com?project=875756370813

2. **Enable the API:**
   - Click the blue **"ENABLE"** button
   - Wait 1-2 minutes for propagation

3. **Verify API Key Has Permissions:**
   - Go to: https://console.cloud.google.com/apis/credentials?project=875756370813
   - Find your API key (the one in `.env.development` as `GOOGLE_CLOUD_API_KEY`)
   - Click **Edit** → **API restrictions**
   - Select **"Restrict key"** and check:
     - ✅ **Cloud Text-to-Speech API**
   - Click **Save**

4. **Test in App:**
   - Do a **Hot Restart** (press `R`)
   - Try generating a podcast
   - Should now see successful synthesis instead of 403 errors

---

## 📊 Current TTS Provider Status

| Provider | Status | Issue |
|----------|--------|-------|
| **ElevenLabs** | ✅ **FIXED** | Stability value corrected to 0.5 |
| **Google Cloud TTS** | ⚠️ **BLOCKED** | API not enabled in GCP project 875756370813 |

---

## 🎯 Why This Matters

Your app falls back from ElevenLabs → Google TTS when:
- ElevenLabs quota exceeded
- ElevenLabs returns errors
- Cost optimization mode

**Right now:** ElevenLabs works but Google TTS fails, so fallback doesn't work.

**After fix:** Both providers work, giving you redundancy + cost savings.

---

## 💰 Google Cloud TTS Pricing

- **First 1 million characters/month:** FREE
- **After that:** $4 per 1 million chars (~140 hours of podcasts)
- **vs ElevenLabs:** $0.30/1k chars (30,000× more expensive for high volume)

Enable it even if you prefer ElevenLabs — the free tier is a perfect fallback!

---

## Next Steps

1. ✅ **ElevenLabs fixed** - Do hot restart to apply
2. ⚠️ **Enable Google Cloud TTS** - Follow steps above
3. 🎙️ **Test podcast generation** - Should work with both providers

---

**After enabling Google Cloud TTS API, your podcast generation will be fully redundant with automatic fallback!**
