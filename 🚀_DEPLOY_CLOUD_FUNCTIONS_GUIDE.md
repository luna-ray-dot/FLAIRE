# 🚀 CLOUD FUNCTIONS DEPLOYMENT GUIDE

## ✅ PRE-DEPLOYMENT CHECKLIST

### Environment Variables Status
- ✅ **functions/.env** exists with all API keys
- ✅ **Firebase Project**: maxx-a1e63 (current)
- ✅ **TypeScript Build**: Successful (0 errors)
- ✅ **Node Runtime**: nodejs20

### API Keys Configured:
- ✅ OPENAI_API_KEY
- ✅ GEMINI_API_KEY
- ✅ CLAUDE_API_KEY
- ✅ BRAVE_API_KEY
- ✅ YOUTUBE_API_KEY
- ✅ GOOGLE_MAPS_API_KEY
- ✅ ELEVENLABS_API_KEY
- ✅ GIPHY_API_KEY
- ✅ CLOUDCONVERT_API_KEY
- ✅ PDF_CO_API_KEY
- ✅ STRIPE_SECRET_KEY (placeholder)
- ✅ STRIPE_WEBHOOK_SECRET (placeholder)
- ✅ ENCRYPTION_KEY
- ✅ JWT_SECRET

---

## 🚀 DEPLOYMENT STEPS

### Option 1: Deploy All Functions (Recommended)

```bash
cd /home/kali/Desktop/FLAIREmmmm
firebase deploy --only functions
```

**This will deploy:**
- ✅ AI Tutor functions (generateStudyContent, generateExamQuestions, etc.)
- ✅ Image generation functions (Imagen3 integration)
- ✅ Video generation functions (Veo3 integration)
- ✅ Marketplace functions (escrow, plagiarism detection)
- ✅ Browse/Search functions (web search, Brave API)
- ✅ All scheduled functions (cleanup, auto-release)

**Estimated time:** 5-10 minutes

---

### Option 2: Deploy Specific Function Groups

**Deploy only AI Tutor functions:**
```bash
firebase deploy --only functions:generateStudyContent,functions:generateExamQuestions,functions:generateStudyPlan
```

**Deploy only Image Generation:**
```bash
firebase deploy --only functions:generateImageImagen3,functions:generateVideoVeo3
```

**Deploy only Marketplace functions:**
```bash
firebase deploy --only functions:autoReleaseEscrow,functions:onItemApproved,functions:cleanRateLimits
```

---

### Option 3: Test Deployment (Single Function)

**Test with a small function first:**
```bash
firebase deploy --only functions:generateStudyContent
```

---

## 📊 DEPLOYMENT OUTPUT GUIDE

### ✅ Successful Deployment Looks Like:
```
i  deploying functions
i  functions: ensuring required API cloudfunctions.googleapis.com is enabled...
i  functions: ensuring required API cloudbuild.googleapis.com is enabled...
✔  functions: required API cloudfunctions.googleapis.com is enabled
✔  functions: required API cloudbuild.googleapis.com is enabled
i  functions: preparing codebase functions for deployment
i  functions: packaged functions (XXX kB) for uploading
✔  functions: functions folder uploaded successfully

The following functions will deploy:
  - generateStudyContent(us-central1)
  - generateExamQuestions(us-central1)
  ...

✔  Deploy complete!
```

### ❌ Common Errors & Solutions

**Error: "Billing account not configured"**
```
Solution: Enable billing in Firebase Console
→ https://console.firebase.google.com/project/maxx-a1e63/overview
→ Settings → Usage and billing → Modify plan → Upgrade to Blaze
```

**Error: "API not enabled"**
```
Solution: Enable required APIs
→ Cloud Functions API
→ Cloud Build API
→ Cloud Run API
```

**Error: "Deployment quota exceeded"**
```
Solution: Wait a few minutes or upgrade quota limits
```

**Error: "Environment secrets not configured"**
```
Solution: Set secrets using Firebase CLI (see below)
```

---

## 🔐 SETTING FIREBASE SECRETS (Alternative to .env)

Firebase recommends using **Firebase Secrets** for production instead of .env files:

### Set Individual Secrets:
```bash
# Set OpenAI API Key
firebase functions:secrets:set OPENAI_API_KEY
# Paste your key when prompted

# Set Gemini API Key
firebase functions:secrets:set GEMINI_API_KEY

# Set Claude API Key
firebase functions:secrets:set CLAUDE_API_KEY

# Set Brave Search API Key
firebase functions:secrets:set BRAVE_API_KEY

# Set YouTube API Key
firebase functions:secrets:set YOUTUBE_API_KEY

# Set ElevenLabs API Key
firebase functions:secrets:set ELEVENLABS_API_KEY

# Set Google Cloud API Key
firebase functions:secrets:set GOOGLE_CLOUD_API_KEY

# Set Giphy API Key
firebase functions:secrets:set GIPHY_API_KEY

# Set CloudConvert API Key
firebase functions:secrets:set CLOUDCONVERT_API_KEY

# Set Stripe Keys
firebase functions:secrets:set STRIPE_SECRET_KEY
firebase functions:secrets:set STRIPE_WEBHOOK_SECRET

# Set Encryption Keys
firebase functions:secrets:set ENCRYPTION_KEY
firebase functions:secrets:set JWT_SECRET
```

### View Current Secrets:
```bash
firebase functions:secrets:access OPENAI_API_KEY
```

### List All Secrets:
```bash
firebase functions:secrets:list
```

**Note:** After setting secrets, redeploy functions:
```bash
firebase deploy --only functions
```

---

## 📝 POST-DEPLOYMENT TESTING

### 1. Check Function Status
```bash
firebase functions:log
```

### 2. Test a Function (Example)
```bash
# In Flutter app, call the function:
final result = await FirebaseFunctions.instance
    .httpsCallable('generateStudyContent')
    .call({
      'prompt': 'Explain quantum mechanics',
      'subject': 'Physics',
      'difficulty': 'intermediate'
    });
print(result.data);
```

### 3. Monitor Function Logs
```bash
# View real-time logs
firebase functions:log --only generateStudyContent

# View last 100 lines
firebase functions:log --lines 100
```

### 4. Check Function URLs
```bash
firebase functions:list
```

---

## 🔥 QUICK DEPLOY COMMANDS

### Deploy Everything (Full Deployment)
```bash
cd /home/kali/Desktop/FLAIREmmmm && firebase deploy --only functions
```

### Deploy with Build First
```bash
cd /home/kali/Desktop/FLAIREmmmm/functions && npm run build && cd .. && firebase deploy --only functions
```

### Force Redeploy All Functions
```bash
firebase deploy --only functions --force
```

---

## 🎯 ESTIMATED DEPLOYMENT TIME

| Deployment Type | Time | Cost |
|----------------|------|------|
| Single function | 1-2 min | Free tier OK |
| 5-10 functions | 3-5 min | Free tier OK |
| All functions (30+) | 5-10 min | Requires Blaze plan |

---

## 💰 PRICING CONSIDERATIONS

### Free Tier (Spark Plan)
- ❌ Cannot deploy Cloud Functions
- ✅ Can use Firebase Auth, Firestore, Storage

### Blaze Plan (Pay-as-you-go)
- ✅ 2 million invocations/month FREE
- ✅ 400,000 GB-seconds/month FREE
- ✅ 200,000 CPU-seconds/month FREE
- 💵 After free tier: ~$0.40 per million invocations

**Recommendation:** Upgrade to Blaze plan for Cloud Functions

---

## 🆘 TROUBLESHOOTING

### Problem: "firebase: command not found"
**Solution:**
```bash
npm install -g firebase-tools
firebase login
```

### Problem: "Error: Cannot find module 'dotenv'"
**Solution:**
```bash
cd functions
npm install
```

### Problem: "TypeScript compilation errors"
**Solution:**
```bash
cd functions
npm run build
# Fix any errors shown
```

### Problem: "Functions not showing in Firebase Console"
**Solution:**
1. Check deployment succeeded: `firebase functions:list`
2. Refresh Firebase Console
3. Check correct project: `firebase use maxx-a1e63`

### Problem: ".env file not loaded"
**Solution:**
```bash
# Ensure .env is in functions/ directory
ls -la /home/kali/Desktop/FLAIREmmmm/functions/.env

# Check dotenv is loaded in index.ts
head -n 10 functions/src/index.ts
```

---

## 🎉 READY TO DEPLOY!

**Current Status:**
- ✅ Environment configured
- ✅ TypeScript compiled successfully
- ✅ Firebase project selected (maxx-a1e63)
- ✅ All API keys present in .env

**Next Step:**
Run the deployment command below:

```bash
cd /home/kali/Desktop/FLAIREmmmm
firebase deploy --only functions
```

**Estimated Time:** 5-10 minutes  
**Expected Outcome:** All 30+ cloud functions deployed and accessible

---

## 📚 ADDITIONAL RESOURCES

- Firebase Functions Documentation: https://firebase.google.com/docs/functions
- Firebase Secrets Management: https://firebase.google.com/docs/functions/config-env
- Firebase Console: https://console.firebase.google.com/project/maxx-a1e63/functions
- Firebase Pricing: https://firebase.google.com/pricing

---

**Document Created:** December 28, 2025  
**Project:** FLAIRE Educational Platform  
**Firebase Project:** maxx-a1e63  
**Status:** ✅ Ready for deployment
