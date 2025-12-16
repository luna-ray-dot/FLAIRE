# 🚀 Imagen 3 Deployment Guide

## ✅ Completed Automatically
- Flutter client `ImageGenerationService` updated to call Firebase callable
- Cloud Function `generateImageWithImagen` created and **DEPLOYED**
- Using default Firebase Storage bucket: `maxx-a1e63.appspot.com`

## ⚠️ MANUAL STEPS REQUIRED (Google Cloud Console)

### 1. Enable Vertex AI API
1. Go to: https://console.cloud.google.com/apis/library/aiplatform.googleapis.com?project=maxx-a1e63
2. Click **"Enable"**

### 2. Grant IAM Permissions to Cloud Functions Service Account
1. Go to: https://console.cloud.google.com/iam-admin/iam?project=maxx-a1e63
2. Find the service account: `maxx-a1e63@appspot.gserviceaccount.com`
3. Click the pencil icon to edit
4. Add these roles:
   - **Vertex AI User** (`roles/aiplatform.user`)
   - **Storage Object Admin** (`roles/storage.objectAdmin`) - if not already present
   - **Service Account Token Creator** (`roles/iam.serviceAccountTokenCreator`) - for signed URLs

### 3. Test the Function
Once permissions are set, the Flutter app will automatically use Imagen 3 when calling:
```dart
ImageGenerationService().generateImage(prompt: "a beautiful sunset over mountains")
```

## Architecture Flow
```
Flutter App
    ↓ (calls Firebase Callable)
generateImageWithImagen (Cloud Function)
    ↓ (calls Vertex AI)
Imagen 3 (imagen-3.0-generate-001)
    ↓ (returns base64 image)
Cloud Storage (saves PNG)
    ↓ (generates signed URL)
Flutter App (downloads & displays)
```

## Testing
After deployment, the Flutter app will automatically use the new backend when calling `ImageGenerationService().generateImage(prompt: "...")`.

If the callable fails (e.g., function not deployed yet), it will gracefully fall back to Pollinations.ai and then Picsum.
