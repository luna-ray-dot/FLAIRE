# ✅ PINECONE 2025 UI: UPDATED SETUP GUIDE

**Date:** December 29, 2025  
**Issue:** New Pinecone UI with "Configuration" vs "Custom settings" tabs  
**Solution:** Use "Custom settings" tab for manual embedding control

---

## 🎯 THE ISSUE YOU DISCOVERED

Pinecone's new UI has **TWO tabs** for creating indexes:

1. **Configuration** (default) - Pinecone's integrated embedding
2. **Custom settings** - Manual embedding control (what you need!)

You were on the **Configuration** tab which doesn't show dimensions!

---

## ✅ CORRECT SETUP PROCESS (2025 UI)

### **STEP 1: Navigate to Index Creation**

Go to: https://app.pinecone.io/

Click: **"Create a new index"** button

---

### **STEP 2: Switch to "Custom settings" Tab** ⚠️ CRITICAL!

At the top of the page, you'll see:

```
┌────────────────────┬──────────────────┐
│ Configuration      │ Custom settings  │ ⬅️ CLICK HERE!
└────────────────────┴──────────────────┘
```

**❌ DON'T USE:** Configuration tab (Pinecone's inference API)  
**✅ USE:** Custom settings tab (your own embeddings)

---

### **STEP 3: Fill in the Custom Settings Form**

After clicking "Custom settings", you'll see:

```
┌─────────────────────────────────────────────────┐
│  Index name *                                   │
│  ┌─────────────────────────────────┐            │
│  │ flaire-podcast-vectors          │            │
│  └─────────────────────────────────┘            │
│                                                 │
│  Dimensions *          ⬅️ THIS FIELD EXISTS!   │
│  ┌─────────────────────────────────┐            │
│  │ 768                             │            │
│  └─────────────────────────────────┘            │
│                                                 │
│  Metric                                         │
│  ○ euclidean  ● cosine  ○ dotproduct           │
│                                                 │
│  Capacity mode                                  │
│  [Serverless] [Pod-based]                       │
│                                                 │
│  Cloud provider                                 │
│  ○ AWS  ○ GCP  ○ Azure                         │
│                                                 │
│  Region                                         │
│  [Select region ▼]                              │
│                                                 │
│  Deletion protection                            │
│  [ ] Enable deletion protection                 │
│                                                 │
│              [Create Index]                     │
│                                                 │
└─────────────────────────────────────────────────┘
```

---

### **STEP 4: Enter Exact Values**

**Index name:**
```
flaire-podcast-vectors
```

**Dimensions:** ⚠️ CRITICAL!
```
768
```

**Metric:**
```
cosine (select the radio button)
```

**Capacity mode:**
```
Serverless (recommended, FREE tier)
```

**Cloud provider:**
```
AWS or GCP (either works)
```

**Region:**
```
us-east-1 (or closest to you)
```

**Deletion protection:**
```
Leave unchecked (optional)
```

---

### **STEP 5: Create the Index**

Click: **"Create Index"** button at bottom

Wait: 30-60 seconds for index to initialize

Status should show: **"Ready"** ✅

---

## 🎓 WHY "CUSTOM SETTINGS" NOT "CONFIGURATION"?

### **Configuration Tab (❌ Wrong for your app):**

- Pinecone's **inference API** (integrated embedding)
- **Pinecone** converts your text to vectors automatically
- Uses **their** embedding models (e.g., `pinecone-sparse-english-v0`)
- You **don't control** dimensions
- **NO dimensions field visible!**
- ❌ **Won't work with Gemini embeddings!**

### **Custom Settings Tab (✅ Correct for your app):**

- Traditional Pinecone behavior
- **You** generate embeddings (using Gemini)
- **You** control dimensions (768 for Gemini)
- **You** upsert vectors directly
- Dimensions field is **visible and required**
- ✅ **Works with your app!**

---

## 📊 YOUR APP'S EMBEDDING FLOW

```
Your App:
  Document → Gemini Embedding API → 768-dimensional vector
                                                ↓
  Pinecone Index (Custom settings, 768 dimensions)
                                                ↓
  Ultra-fast vector search (5-50ms)
```

**If you used Configuration tab:**
```
Your App:
  Document → Gemini Embedding API → 768-dimensional vector
                                                ↓
  Pinecone Index (inference API, expects TEXT not vectors)
                                                ↓
  ❌ ERROR: Type mismatch!
```

---

## ✅ VERIFICATION CHECKLIST

After creating the index:

```
[ ] Used "Custom settings" tab (NOT Configuration)
[ ] Index name: flaire-podcast-vectors
[ ] Dimensions: 768
[ ] Metric: cosine
[ ] Capacity: Serverless
[ ] Status: Ready ✅
```

---

## 🔍 WHAT EACH TAB LOOKS LIKE

### **Configuration Tab (What You Saw First):**

Shows:
- Index configured for `pinecone-sparse-english-v0`
- Modality: Text
- Vector type: Sparse
- Max input: 512 tokens
- **NO dimensions field!**
- Integrated embedding toggle

This is for using Pinecone's embedding models.

### **Custom Settings Tab (What You Need):**

Shows:
- Index name field
- **Dimensions field** ⬅️ 768 here!
- Metric selection
- Capacity mode
- Cloud provider
- Region

This is for using your own embeddings.

---

## 🎯 AFTER INDEX CREATION

### **1. Get Your API Key**

- Click your profile (top right)
- Click "API Keys"
- Copy your API key (starts with `pcsk_`)

### **2. Add to .env File**

Open: `/home/kali/Desktop/FLAIREmmmm/.env`

Add:
```bash
PINECONE_API_KEY=pcsk_your_actual_key_here
PINECONE_ENVIRONMENT=us-east-1
PINECONE_INDEX_NAME=flaire-podcast-vectors
```

### **3. Restart Your App**

```bash
flutter run
```

### **4. Verify in Console**

Look for:
```
🚀 Initializing Pinecone vector store...
✅ Pinecone ready for ultra-fast semantic search! ⚡
```

---

## 🚨 TROUBLESHOOTING

### **"I don't see Custom settings tab"**

**Solution:**
1. Make sure you're on "Create a new index" page
2. Look at the very top of the form
3. Should see: `Configuration | Custom settings`
4. If not, try refreshing page

---

### **"Custom settings still doesn't show dimensions"**

**Cause:** Browser cache or account issue

**Solution:**
1. Hard refresh: `Ctrl+Shift+R` or `Cmd+Shift+R`
2. Try different browser
3. Log out and log back in
4. Contact Pinecone support

---

### **"I already created index with Configuration"**

**Solution:**
1. Delete the existing index
2. Create new one using "Custom settings" tab
3. Make sure dimensions = 768

---

## 💡 KEY TAKEAWAYS

1. **Pinecone has 2 index types now:**
   - Configuration (their embeddings)
   - Custom settings (your embeddings)

2. **Your app needs Custom settings** because:
   - You generate embeddings with Gemini
   - You need 768 dimensions
   - You upsert vectors directly

3. **Configuration tab won't work** because:
   - No dimensions field
   - Expects text, not vectors
   - Uses Pinecone's models, not Gemini

4. **Always use Custom settings tab!**

---

## ✅ FINAL SETUP SUMMARY

```
Step 1: https://app.pinecone.io/ → "Create a new index"
Step 2: Click "Custom settings" tab ⚠️
Step 3: Index name: flaire-podcast-vectors
Step 4: Dimensions: 768
Step 5: Metric: cosine
Step 6: Capacity: Serverless
Step 7: Create Index
Step 8: Copy API key
Step 9: Add to .env file
Step 10: Restart app
```

---

## 📞 NEXT STEPS

**After creating index with Custom settings:**

Say: **"INDEX CREATED WITH CUSTOM SETTINGS"**

Then I'll help you:
1. Get the API key
2. Configure .env file
3. Test the integration
4. Verify 1000× speed improvement

---

**Status:** ✅ **Solution Found! Use "Custom settings" tab**

**Updated:** December 29, 2025 (based on user discovery)

**Thank you for finding this UI change!** 🎉
