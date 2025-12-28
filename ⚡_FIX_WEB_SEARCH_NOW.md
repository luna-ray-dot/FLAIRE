# ⚡ QUICK FIX: Web Search Not Working

## 🎯 The Problem
Web search isn't working due to backend service or API configuration issues.

---

## ✅ Quick Diagnosis

### Step 1: Test the Backend
```bash
curl https://us-central1-maxx-a1e63.cloudfunctions.net/api/browse/health
```

**Expected**: `{"ok":true,"service":"browse",...}`

- ✅ **Works?** → Backend is running, check if you're signed in
- ❌ **Fails?** → Backend needs deployment or configuration

### Step 2: Check Error Message in App

Try web search in the app and check the error:

| Error Message | Cause | Fix |
|--------------|-------|-----|
| **Authentication required** | Not signed in | Sign in to your account |
| **Rate limit reached** | Too many requests | Wait 1 minute |
| **Network error** | No internet/firewall | Check connection |
| **Search service unavailable** | Backend not configured | See Backend Setup below |

---

## 🚀 Quick Fixes

### Fix 1: Make Sure You're Signed In
```
1. Open the app
2. Sign in with your account
3. Try web search again
```

### Fix 2: Check Internet Connection
```bash
ping google.com
```

### Fix 3: Wait for Rate Limit Reset
If you see "Rate limit reached", just wait 60 seconds.

---

## 🔧 Backend Setup (For Admins/Developers)

### Requirements
- ✅ Brave Search API key
- ✅ OpenAI API key  
- ✅ Firebase Functions deployed

### Quick Setup
```bash
cd /home/kali/Desktop/FLAIREmmmm/functions

# Configure API keys
firebase functions:config:set brave.api_key="YOUR_BRAVE_API_KEY"
firebase functions:config:set openai.api_key="YOUR_OPENAI_API_KEY"

# Deploy
firebase deploy --only functions:api

# Test
curl https://us-central1-maxx-a1e63.cloudfunctions.net/api/browse/health
```

### Get API Keys
- **Brave Search**: https://brave.com/search/api/ (Free tier: 2,000 queries/month)
- **OpenAI**: https://platform.openai.com/api-keys (GPT-5-mini model)

---

## 🔄 Fallback Option: Client-Side Search

If backend is unavailable, enable client-side fallback with Gemini:

```bash
cd /home/kali/Desktop/FLAIREmmmm

# Create .env if it doesn't exist
cp .env.example .env

# Edit .env and add:
# GEMINI_API_KEY=AIzaSy...  # Get from https://aistudio.google.com/app/apikey

# Restart app
flutter clean && flutter pub get && flutter run
```

---

## 🧪 Test It

Once configured, try these in the AI Tutor:

1. **Explicit search**:
   ```
   search web for latest Python tutorials
   ```

2. **Automatic search** (AI detects need):
   ```
   what is the weather today
   who won the latest World Cup
   ```

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────┐
│  User Query in AI Tutor                 │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  Firebase Functions Backend (Primary)   │
│  /api/browse/answer                     │
├─────────────────────────────────────────┤
│  1. Brave Search API → Search results   │
│  2. Fetch & Extract → Page content      │
│  3. OpenAI GPT-5-mini → Synthesize      │
│     answer with [1], [2] citations      │
└──────────────┬──────────────────────────┘
               │
               ▼ (if backend fails)
┌─────────────────────────────────────────┐
│  Client-Side Fallback                   │
├─────────────────────────────────────────┤
│  1. Try: Gemini + Google Search Tool    │
│  2. Fallback: DuckDuckGo HTML scraping  │
└─────────────────────────────────────────┘
```

---

## 📊 Configuration Status Check

### Backend Status
```bash
# Check health
curl https://us-central1-maxx-a1e63.cloudfunctions.net/api/browse/health

# Check config (requires Firebase CLI + auth)
cd functions
firebase functions:config:get
```

### Client Status
```bash
# Check if Gemini API key is set
cat .env | grep GEMINI_API_KEY
```

---

## 🆘 Still Not Working?

1. **Check logs**:
   ```bash
   flutter logs | grep -i "web search\|browse"
   ```

2. **Test backend authentication**:
   - Make sure you're signed in
   - Try signing out and back in

3. **Verify API keys**:
   - Brave API: https://api.search.brave.com/app/keys
   - OpenAI API: https://platform.openai.com/api-keys

4. **Read full documentation**:
   - See: `✅_WEB_SEARCH_FIX_COMPLETE.md`

---

## 📚 Resources

- **Brave Search API**: https://brave.com/search/api/
- **OpenAI Platform**: https://platform.openai.com/api-keys
- **Gemini API**: https://aistudio.google.com/app/apikey
- **Backend Code**: `functions/src/browse/`
- **Client Code**: `lib/services/browse_backend_service.dart`
- **Full Guide**: `✅_WEB_SEARCH_FIX_COMPLETE.md`

---

**Status**: ✅ **Error messages improved** - Now shows clear guidance for all failure scenarios!

