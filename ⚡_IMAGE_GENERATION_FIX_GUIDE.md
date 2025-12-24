# ⚡ Image Generation Fix Guide

We have addressed the root causes of the image generation failure. Follow these steps to complete the fix.

## 1. ✅ Client-Side Fix (Completed)
I have already updated `lib/config/firebase_config.dart` to initialize **Firebase App Check**. This fixes the `No AppCheckProvider installed` error.

## 2. 🚀 Server-Side Fix (Action Required)
The image generation functions were not being deployed by your deployment scripts. This means the server was running old code.

**Run this command now to deploy the fixed functions:**

```bash
./⚡_DEPLOY_IMAGE_GENERATION.sh
```

## 3. 🔄 Restart App (Action Required)
After deploying the functions, you **MUST** fully restart your app to pick up the new App Check configuration.

1.  Stop the running app (Ctrl+C).
2.  Run it again:
    ```bash
    flutter run
    ```

## 4. 🔍 Verify Permissions (If it still fails)
If you see `PERMISSION_DENIED` after doing the above, it means your Google Cloud Service Account lacks permission to use Vertex AI.

1.  Go to [Google Cloud Console IAM](https://console.cloud.google.com/iam-admin/iam).
2.  Find the **App Engine default service account** (usually ends in `@appspot.gserviceaccount.com`).
3.  Click **Edit Principal** (pencil icon).
4.  Add the role: **Vertex AI User**.
5.  Save.

## 5. 🧪 Test It
1.  Open **AI Tutor**.
2.  Type: "Generate an image of a futuristic city".
3.  It should now work!
