# 🔒 FLAIRE Security Setup Guide

## Overview

This guide explains how to securely configure API keys for FLAIRE using Firebase Cloud Functions. **Never expose API keys in client-side code!**

## Architecture

```
┌─────────────────┐        ┌─────────────────────┐        ┌──────────────────┐
│   Flutter App   │  ───►  │  Firebase Functions │  ───►  │    AI APIs       │
│  (AIProxyService)│       │  (Secure Backend)   │        │ Claude/OpenAI/   │
│                 │        │  API Keys stored    │        │ Gemini           │
└─────────────────┘        └─────────────────────┘        └──────────────────┘
```

## Step 1: Configure Firebase Functions Environment

### Set API Keys (Run these commands once)

```bash
cd functions

# Set OpenAI API Key
firebase functions:config:set openai.api_key="sk-proj-YOUR_OPENAI_KEY"

# Set Claude (Anthropic) API Key  
firebase functions:config:set anthropic.api_key="sk-ant-api03-YOUR_CLAUDE_KEY"

# Set Gemini API Key
firebase functions:config:set google.gemini_api_key="YOUR_GEMINI_KEY"

# Set SendGrid API Key
firebase functions:config:set sendgrid.api_key="SG.YOUR_SENDGRID_KEY"

# Set Stripe Secret Key (for webhooks)
firebase functions:config:set stripe.secret_key="sk_live_YOUR_STRIPE_KEY"

# Set Flutterwave Secret Key
firebase functions:config:set flutterwave.secret_key="FLWSECK_YOUR_KEY"
```

### Verify Configuration

```bash
firebase functions:config:get
```

You should see output like:
```json
{
  "openai": { "api_key": "sk-proj-..." },
  "anthropic": { "api_key": "sk-ant-..." },
  "google": { "gemini_api_key": "..." },
  "sendgrid": { "api_key": "SG...." },
  "stripe": { "secret_key": "sk_live_..." },
  "flutterwave": { "secret_key": "FLWSECK_..." }
}
```

## Step 2: Deploy Firebase Functions

```bash
# Build TypeScript
npm run build

# Deploy functions
firebase deploy --only functions
```

## Step 3: Update Flutter App Configuration

### In `lib/config/ai_config.dart`:

```dart
class AIConfig {
  // Enable secure proxy for production
  static bool useSecureProxy = true;
  
  // Disable direct API calls in production
  static bool allowDirectAPICalls = false;
}
```

### In `lib/services/chatgpt_service_v2.dart`:

```dart
class ChatGPTServiceV2 {
  // Enable secure proxy
  static bool useSecureProxy = true;
}
```

## Step 4: Remove API Keys from Client

### Clean `.env.development` for production:

Remove or empty these values:
```env
OPENAI_API_KEY=
CLAUDE_API_KEY=
GEMINI_API_KEY=
SENDGRID_API_KEY=
```

### Configure `.env.development`:

All environment variables are managed in `.env.development`. API keys for AI services are stored
in Firebase Functions secrets for security, not in the .env file.

## Available Firebase Functions

After deployment, these functions are available:

| Function | Description | Rate Limit |
|----------|-------------|------------|
| `claudeChat` | Chat with Claude (Sonnet 4.5) | 50/min |
| `openaiChat` | Chat with OpenAI (GPT-4) | 50/min |
| `geminiChat` | Chat with Gemini | 50/min |
| `geminiGenerateImage` | Generate images (Imagen 3) | 10/min |
| `geminiGenerateVideo` | Generate videos (Veo 3) | 3/5min |
| `checkVideoStatus` | Poll video generation status | - |
| `aiCompletion` | Auto-select best provider | 50/min |
| `getAIUsageStats` | Get user's AI usage stats | - |

## Using AIProxyService in Flutter

```dart
import 'package:flaire/services/ai_proxy_service.dart';

final aiProxy = AIProxyService();

// Simple chat
final response = await aiProxy.chat('Explain photosynthesis');
print(response);

// Claude specifically
final claudeResponse = await aiProxy.claudeChat(
  messages: [
    {'role': 'user', 'content': 'Explain quantum physics'}
  ],
  systemPrompt: 'You are a physics tutor',
);

// Generate image
final imageResult = await aiProxy.generateImage(
  prompt: 'Educational diagram of the water cycle',
  aspectRatio: '16:9',
);

// Generate video (async)
final videoOp = await aiProxy.startVideoGeneration(
  prompt: 'Animation showing cell division',
  duration: 5,
);

// Wait for video
final video = await aiProxy.waitForVideo(videoOp.operationId);
```

## Monitoring & Costs

### View AI Usage

```dart
final stats = await aiProxy.getUsageStats(
  startDate: DateTime.now().subtract(Duration(days: 30)),
);

print('Total requests: ${stats.totalRequests}');
print('Total cost: \$${stats.totalCost.toStringAsFixed(2)}');
```

### View in Firebase Console

1. Go to Firebase Console → Functions
2. Check logs for usage patterns
3. View Firestore → `ai_usage` collection for detailed logs

## Rate Limiting

Rate limits are enforced per user:

- **Chat endpoints**: 50 requests/minute
- **Image generation**: 10 requests/minute  
- **Video generation**: 3 requests/5 minutes

Exceeding limits returns `RateLimitException`.

## Security Best Practices

1. ✅ **Never commit API keys** to version control
2. ✅ **Use Firebase Functions** for all AI API calls
3. ✅ **Set `useSecureProxy = true`** in production
4. ✅ **Set `allowDirectAPICalls = false`** in production
5. ✅ **Add `.env` files to `.gitignore`**
6. ✅ **Rotate keys regularly**
7. ✅ **Monitor usage** in Firebase Console

## Troubleshooting

### "Rate limit exceeded"

Wait for the rate limit window to reset (usually 1 minute).

### "User must be authenticated"

Ensure user is signed in before making AI requests:
```dart
if (FirebaseAuth.instance.currentUser == null) {
  // Redirect to login
}
```

### "API key not configured"

Check Firebase Functions config:
```bash
firebase functions:config:get
```

### Functions not working after deploy

Check function logs:
```bash
firebase functions:log
```

## Contact

For issues with this setup, contact the FLAIRE development team.
