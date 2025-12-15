# 🚀 QUICK START - GET BRAVE SEARCH API KEY (2 MINUTES)

## WHY YOU NEED THIS

Your AI Tutor web search needs a FREE Brave Search API key to provide:
- ✅ **Real-time, current information** (not outdated like DuckDuckGo)
- ✅ **Clickable sources** with full URLs
- ✅ **Accurate answers** to current events
- ✅ **2000 free queries per month**

---

## GET YOUR FREE API KEY NOW

### Step 1: Visit Brave Search API
🔗 **https://brave.com/search/api/**

### Step 2: Sign Up (30 seconds)
- Click "Get Started" or "Sign Up"
- Use your email (GitHub login also works)
- Create account (no credit card required)

### Step 3: Create API Key (30 seconds)
- Go to dashboard
- Click "Create API Key"
- Choose "Free" tier (2000 queries/month)
- Copy your API key

### Step 4: Add to Your App (1 minute)

Open: `lib/services/brave_search_service.dart`

Find line 10:
```dart
static const String _apiKey = 'YOUR_BRAVE_API_KEY_HERE';
```

Replace with your key:
```dart
static const String _apiKey = 'BSAxxxxxxxxxxxxxxxxxxxxxxxxxxxx';
```

**DONE!** 🎉

---

## VERIFY IT'S WORKING

1. Build and run app:
   ```bash
   flutter run
   ```

2. Open AI Tutor

3. Type: **"who is the president of the usa"**

4. You should see:
   - Current, accurate information
   - Clickable source links
   - Recent publish dates

---

## EXAMPLE OUTPUT (AFTER SETUP)

```
🌐 Web Search Results

Based on current web search results:

1. **[Donald Trump - Wikipedia](https://en.wikipedia.org/wiki/Donald_Trump)**
   Donald Trump is the 47th president of the United States...

2. **[White House Official](https://www.whitehouse.gov)**
   Official website of President Donald Trump...

📚 Sources:
[1. Donald Trump - Wikipedia](https://en.wikipedia.org/wiki/Donald_Trump)
[2. White House Official](https://www.whitehouse.gov)

💡 Tap any link above to read more

_Real-time Web Search • 2025-01-20 15:30_
```

---

## IF YOU DON'T WANT TO GET API KEY YET

The app will automatically fall back to:
1. Gemini with Google Search grounding (may not work)
2. DuckDuckGo (works but outdated info)

But for BEST results (like Gemini app), **get the Brave API key** - it's FREE and takes 2 minutes!

---

## ALTERNATIVE: ADD TO ENVIRONMENT CONFIG

For production apps, add to `.env` or environment config:

**Option 1: Environment variable**
```bash
export BRAVE_SEARCH_API_KEY="BSAxxxxxxxxxxxxx"
flutter run --dart-define=BRAVE_SEARCH_API_KEY=BSAxxxxxxxxxxxxx
```

**Option 2: Add to environment_config.dart**
```dart
// lib/config/environment_config.dart
static const String braveSearchApiKey = String.fromEnvironment(
  'BRAVE_SEARCH_API_KEY',
  defaultValue: 'YOUR_KEY_HERE',
);
```

Then in brave_search_service.dart:
```dart
static final String _apiKey = EnvironmentConfig.braveSearchApiKey;
```

---

## API KEY LIMITS (FREE TIER)

- **Queries**: 2000 per month
- **Rate Limit**: 1 query per second
- **Cost**: $0 (FREE)
- **Upgrade**: $5/month for 20,000 queries (optional)

2000 queries = ~65 searches per day - more than enough for testing and personal use!

---

## TROUBLESHOOTING

### "Invalid API key" error
- Double-check you copied the entire key
- Make sure no extra spaces before/after
- Key should start with "BSA"

### "Rate limit exceeded"
- You've used 2000 queries this month
- Wait for monthly reset
- Or upgrade to paid tier ($5/month)

### Still getting old info (Joe Biden instead of Trump)
- Verify API key is set correctly
- Check console logs for "Brave Search" message
- If you see "Falling back to DuckDuckGo", the API key isn't working

---

## NEED HELP?

Check console logs for:
```
🔍 Brave Search: Starting search for "..."
✅ Brave Search: Received X results
```

If you see errors, verify:
1. ✅ API key is set in brave_search_service.dart
2. ✅ Internet connection is working
3. ✅ Haven't exceeded 2000 queries/month

---

## 🎯 BOTTOM LINE

**Time to setup**: 2 minutes  
**Cost**: $0 (FREE)  
**Result**: Real-time, accurate web search just like Gemini app

🔗 **Get your key now**: https://brave.com/search/api/
