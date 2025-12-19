# ⚡ Quick Setup: Giphy API Key

**Time Required**: 5 minutes  
**Cost**: FREE (1000 requests/day)

---

## 🚀 Step 1: Get Giphy API Key

1. **Visit Giphy Developers**:
   ```
   https://developers.giphy.com/
   ```

2. **Create Account** (or sign in):
   - Click "Create an Account" or "Log In"
   - Use GitHub, Google, or email

3. **Create App**:
   - Click "Create an App"
   - Select **"API"** (not SDK)
   - Fill in:
     - **App Name**: `FLAIRE Study Platform`
     - **App Description**: `Student collaboration platform with GIF messaging`
   - Click "Create App"

4. **Copy API Key**:
   - You'll see your API Key immediately
   - Format: `abc123xyz456...` (32 characters)
   - Copy this key!

---

## 📝 Step 2: Add to Environment

### Option A: `.env` File (Development)

Create or edit `/home/kali/Desktop/FLAIREmm/.env`:

```env
# Giphy API Key (for GIF search in chat)
GIPHY_API_KEY=your_actual_giphy_api_key_here
```

### Option B: Environment Variable (Production)

```bash
export GIPHY_API_KEY=your_actual_giphy_api_key_here
```

---

## ✅ Step 3: Verify

The app will automatically detect the API key from `ai_config.dart`:

```dart
static String get giphyAPIKey =>
    const String.fromEnvironment('GIPHY_API_KEY').isNotEmpty
        ? const String.fromEnvironment('GIPHY_API_KEY')
        : dotenv.env['GIPHY_API_KEY'] ?? '';
```

---

## 🔧 Step 4: Test (Optional)

Run this command to test the API:

```bash
curl "https://api.giphy.com/v1/gifs/trending?api_key=YOUR_KEY_HERE&limit=1"
```

**Expected response**: JSON with GIF data ✅

---

## 📊 Free Tier Limits

- ✅ **1000 requests per day** (plenty for a study platform!)
- ✅ **Unlimited projects**
- ✅ **Search, trending, random GIFs**
- ✅ **No credit card required**

### What counts as 1 request?
- 1 search query = 1 request
- Loading trending = 1 request
- Viewing a GIF = 0 requests (uses CDN)

### Typical usage:
- 20 users × 10 GIF searches/day = 200 requests/day
- Well within free tier! 🎉

---

## 🔒 Security Notes

1. **Never commit `.env` to Git**:
   ```bash
   # Already in .gitignore
   .env
   .env.development
   .env.production
   ```

2. **API Key is low-risk**:
   - Only allows reading public GIFs
   - Cannot upload or modify content
   - Rate-limited to 1000/day automatically

3. **For production**: Consider using Firebase Functions as proxy

---

## 🐛 Troubleshooting

### "Giphy API key not configured"
- ✅ Check `.env` file exists
- ✅ Check key has no spaces
- ✅ Restart app after adding key

### "Invalid Giphy API key"
- ❌ Key might be typed wrong
- ❌ App might not be activated yet
- ✅ Regenerate key on Giphy dashboard

### "Too many requests"
- ❌ Exceeded 1000 requests/day
- ✅ Wait until next day (resets at midnight UTC)
- ✅ Consider caching popular GIFs locally

### Rate limit concerns?
- 📊 Add analytics to track usage
- 💾 Cache trending GIFs in Firestore
- ⏰ Show cached GIFs if API limit reached

---

## 📚 API Documentation

- **Giphy Docs**: https://developers.giphy.com/docs/api
- **API Endpoints**: https://developers.giphy.com/docs/api/endpoint
- **Rate Limits**: https://developers.giphy.com/docs/api/#rate-limiting

---

## ✨ What's Next?

Once you have your API key:

1. ✅ Phase 1 & 2: Complete (GIF Model + Service)
2. ⏳ Phase 3: Build GIF Picker Widget (2 hours)
3. ⏳ Phase 4: Integrate with Message Input (30 min)
4. ⏳ Phase 5: Update Chat Display (1 hour)
5. ⏳ Phase 6: Add Full Screen Viewer (45 min)

**Status**: Ready to continue! 🚀

Type "continue" to start Phase 3 (GIF Picker Widget)!
