# 🔄 HOT RESTART REQUIRED FOR ENVIRONMENT VARIABLES

## Critical Issue Identified

**Hot Reload vs Hot Restart:**
- ⚠️ **Hot Reload (r)**: Does NOT reload .env files or environment variables
- ✅ **Hot Restart (R)**: Fully restarts the app and reloads all environment variables

## Why Voice Preview Was Failing

The ElevenLabs API key in `.env.development` requires a **full hot restart** to be loaded into `dotenv.env`. Hot reload only updates changed code, not environment variables.

## Fix Steps

### Option 1: Full Hot Restart (Fastest)
```
Press 'R' in the terminal (capital R, not lowercase r)
```

OR in VS Code:
- Press Ctrl+Shift+F5
- Or press F1 → "Flutter: Hot Restart"

### Option 2: Stop and Restart
```bash
# Stop current run
q

# Start fresh
flutter run
```

## What Changed

Added debug logging to see if API key loads:
```dart
// In v3_alpha_voice_selector.dart
debugPrint('API Key loaded: ${apiKey.isNotEmpty ? "YES" : "NO - EMPTY!"}');
debugPrint('Sending request with headers: xi-api-key: ${apiKey.substring(0, 15)}...');
```

## After Restart

1. Try voice preview again
2. Check debug console for:
   - "API Key loaded: YES (sk_762edef4...)"
   - "Sending request with headers: xi-api-key: sk_762edef4918..."
   - Should see 200 response instead of 401

## If Still Fails After Restart

The .env file might not be in the right location or named correctly:
- Ensure `.env.development` is in root directory
- Contains: `ELEVENLABS_API_KEY=sk_762edef4918aa8570e0d36ff05376325dc52ba0f3366e18b`
- No quotes around the value
- No spaces around =

---

**Next Action:** Press **'R'** for hot restart, then test voice preview!
