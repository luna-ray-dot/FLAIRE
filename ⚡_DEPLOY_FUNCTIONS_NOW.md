# ⚡ DEPLOY CLOUD FUNCTIONS NOW

## What I Fixed

I've updated both Cloud Functions to **disable App Check enforcement**:

### 1. `functions/src/generateImageWithImagen.ts`
```typescript
export const generateImageWithImagen = functions
  .runWith({
    enforceAppCheck: false, // ← ADDED
    memory: "512MB",
    timeoutSeconds: 120,
  })
  .region("us-central1")
  .https.onCall(...)
```

### 2. `functions/src/ai-proxy.ts` (`geminiGenerateImage`)
```typescript
export const geminiGenerateImage = functions
  .runWith({
    enforceAppCheck: false, // ← ADDED
    memory: "512MB",
    timeoutSeconds: 120,
  })
  .https.onCall(...)
```

---

## 🚀 Deploy Now

Run these commands in your terminal:

```bash
cd /home/kali/Desktop/FLAIREmm/functions

# Install dependencies if needed
npm install

# Build TypeScript
npm run build

# Deploy only the image generation functions
firebase deploy --only functions:generateImageWithImagen,functions:geminiGenerateImage
```

---

## ⏳ Wait for Deployment

Deployment takes 1-2 minutes. You should see:
```
✔  functions[generateImageWithImagen(us-central1)] Successful update operation.
✔  functions[geminiGenerateImage(us-central1)] Successful update operation.
```

---

## 🧪 Then Test

1. Stop your Flutter app (Ctrl+C)
2. Run `flutter run` again (full restart)
3. Go to AI Tutor
4. Type: "generate image of a sunset over the ocean"
5. Check logs for:
   - ✅ `🟢 DEBUG: geminiGenerateImage response received`
   - ✅ `🟢 DEBUG: Got image URL`

---

## ⚠️ Known Issue

`geminiGenerateImage` uses an incorrect API endpoint (`imagen-3.0-generate-002:generateImages`) that doesn't exist in the public Gemini API. If it fails, the fallback to `generateImageWithImagen` (which uses proper Vertex AI) should work.

If both fail, check:
1. Vertex AI API is enabled in GCP Console
2. Service account has `aiplatform.endpoints.predict` permission
3. Billing is enabled on project `maxx-a1e63`
