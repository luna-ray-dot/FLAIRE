# 📊 FLAIRE Crash Reporting Setup (Sentry)

## Overview

FLAIRE uses Sentry for crash reporting and error monitoring. The integration is already implemented - you just need to configure the DSN.

## Current Status

✅ **Code Implementation Complete:**
- `sentry_flutter: ^7.18.0` in `pubspec.yaml`
- Sentry initialization in `main.dart`
- Environment config in `lib/config/environment_config.dart`
- Error monitoring service at `lib/services/error_monitoring_service.dart`

⏳ **Configuration Needed:**
- Sentry DSN needs to be added to `.env.development`

## Step 1: Create Sentry Account

1. Go to [sentry.io](https://sentry.io)
2. Sign up for a free account (50K events/month free)
3. Create a new organization (or use existing)

## Step 2: Create Flutter Project

1. In Sentry dashboard, click **Create Project**
2. Select **Flutter** as the platform
3. Name your project (e.g., "flaire-mobile")
4. Click **Create Project**

## Step 3: Get Your DSN

After creating the project, Sentry will show you the DSN. It looks like:

```
https://abc123xyz@o123456.ingest.sentry.io/7890123
```

## Step 4: Configure FLAIRE

### Environment Configuration

Add to `.env.development`:
```env
SENTRY_DSN=https://your-key@o123456.ingest.sentry.io/7890123
ENABLE_CRASH_REPORTING=true
```

## Step 5: Verify Setup

Run the app and check logs for:
```
🔐 Initializing Sentry error monitoring...
✅ Sentry initialized
```

If you see:
```
⚠️ Sentry not configured - error monitoring disabled
```
The DSN is not set or is empty.

## How It Works

### Automatic Error Capture

Sentry automatically captures:
- Uncaught exceptions
- Flutter framework errors
- Native crashes (iOS/Android)
- ANRs (App Not Responding)

### Performance Monitoring

With `tracesSampleRate` configured:
- Production: 10% of transactions sampled
- Development: 100% of transactions sampled

### User Context

User information is automatically attached:
- User ID (from Firebase Auth)
- Email (if available)
- Device info

### Manual Error Reporting

To manually report errors:

```dart
import 'package:sentry_flutter/sentry_flutter.dart';

try {
  // Your code
} catch (e, stack) {
  await Sentry.captureException(e, stackTrace: stack);
}
```

### Custom Context

Add custom context to errors:

```dart
Sentry.configureScope((scope) {
  scope.setTag('feature', 'ai_tutor');
  scope.setExtra('document_id', docId);
});
```

## Sentry Dashboard Features

Once configured, you can:

1. **View Crashes**: See all crashes with stack traces
2. **User Impact**: See how many users are affected
3. **Release Tracking**: Track issues by app version
4. **Alerts**: Set up email/Slack alerts for new issues
5. **Performance**: Monitor app performance

## Source Maps (Optional)

For readable stack traces in production:

1. Install Sentry CLI:
```bash
npm install -g @sentry/cli
```

2. Upload source maps after build:
```bash
sentry-cli releases files YOUR_RELEASE_NAME upload-sourcemaps ./build
```

## Firebase Crashlytics Integration

FLAIRE also has Firebase Crashlytics integrated as a backup:
- `firebase_crashlytics` in `pubspec.yaml`
- Configured in `main.dart`

Both services run in parallel for maximum coverage.

## Troubleshooting

### DSN Not Working

1. Check DSN format (should start with `https://`)
2. Verify project exists in Sentry dashboard
3. Check network connectivity

### Too Many Events

1. Adjust `tracesSampleRate` in `main.dart`
2. Add filtering for known issues

### Missing Stack Traces

1. Ensure ProGuard/R8 rules include Sentry
2. Upload debug symbols for release builds

## Contact

For Sentry setup issues, refer to:
- [Sentry Flutter Docs](https://docs.sentry.io/platforms/flutter/)
- [Sentry Dashboard](https://sentry.io)
