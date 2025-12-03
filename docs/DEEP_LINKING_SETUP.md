# Deep Linking Setup Guide

## Overview

FLAIRE supports deep linking via:
- **Custom URL Scheme**: `flaire://` (for app-to-app communication)
- **Universal Links (iOS)**: `https://app.flaire.io/` and `https://flaire.io/`
- **App Links (Android)**: `https://app.flaire.io/` and `https://flaire.io/`

## Supported Deep Link Routes

| Route | URL Pattern | Description |
|-------|-------------|-------------|
| Flashcard Session | `flaire://flashcard/{sessionId}?subject=X&topic=Y` | Opens a specific flashcard study session |
| Daily Queue | `flaire://study` | Opens the daily study queue |
| Battle Invite | `flaire://battle/{battleId}` | Joins a battle session |
| Course Detail | `flaire://course/{courseId}` | Opens course details |
| Exam | `flaire://exam/{examId}` | Opens exam in proctored mode |
| Achievement | `flaire://achievement/{achievementId}` | Shows achievement detail |
| Review Session | `flaire://review/{sessionId}` | Opens review session |
| Timetable Event | `flaire://timetable/{eventId}` | Opens timetable with event |
| Document Share | `flaire://share/{documentId}?courseId=X` | Opens shared document |

## Platform Configuration

### Android (Already Configured)

The Android deep link configuration is in `android/app/src/main/AndroidManifest.xml`:

```xml
<!-- Custom URL Scheme -->
<intent-filter>
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="flaire" />
</intent-filter>

<!-- App Links -->
<intent-filter android:autoVerify="true">
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data
        android:scheme="https"
        android:host="app.flaire.io"
        android:pathPrefix="/" />
</intent-filter>
```

### iOS (Already Configured)

The iOS deep link configuration is in `ios/Runner/Info.plist`:

```xml
<!-- Custom URL Scheme -->
<dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLSchemes</key>
    <array>
        <string>flaire</string>
    </array>
</dict>
```

And the Associated Domains entitlement in `ios/Runner/Runner.entitlements`:

```xml
<key>com.apple.developer.associated-domains</key>
<array>
    <string>applinks:app.flaire.io</string>
    <string>applinks:flaire.io</string>
</array>
```

## Server Configuration (Required for Universal/App Links)

### 1. Apple App Site Association (iOS Universal Links)

Host the file at `https://app.flaire.io/.well-known/apple-app-site-association`:

```json
{
  "applinks": {
    "apps": [],
    "details": [
      {
        "appID": "TEAM_ID.com.flaire.app",
        "paths": [
          "/flashcard/*",
          "/study/*",
          "/battle/*",
          "/course/*",
          "/exam/*",
          "/achievement/*",
          "/invite/*",
          "/share/*",
          "/*"
        ]
      }
    ]
  },
  "webcredentials": {
    "apps": ["TEAM_ID.com.flaire.app"]
  }
}
```

**Important:**
1. Replace `TEAM_ID` with your Apple Developer Team ID
2. The file must be served with `Content-Type: application/json`
3. The file must NOT have a file extension
4. The server must use HTTPS with a valid certificate

### 2. Android Asset Links (Android App Links)

Host the file at `https://app.flaire.io/.well-known/assetlinks.json`:

```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "com.flaire.app",
      "sha256_cert_fingerprints": [
        "SHA256_FINGERPRINT_DEBUG",
        "SHA256_FINGERPRINT_RELEASE"
      ]
    }
  }
]
```

**To get SHA256 fingerprints:**

```bash
# Debug keystore
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android

# Release keystore
keytool -list -v -keystore your-release-key.keystore -alias your-key-alias
```

## Flutter Integration

### 1. Initialize in main.dart

```dart
import 'package:flutter/material.dart';
import 'services/deep_link_handler.dart';
import 'services/deep_link_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // ... other initialization
  
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    
    // Set navigator key for deep linking
    DeepLinkHandler.setNavigatorKey(_navigatorKey);
    
    // Initialize deep link service
    DeepLinkService.instance.initialize().then((_) {
      // Process any pending links after navigation is ready
      WidgetsBinding.instance.addPostFrameCallback((_) {
        DeepLinkService.instance.processPendingLinks();
      });
    });
  }

  @override
  void dispose() {
    DeepLinkService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      // ... rest of app
    );
  }
}
```

### 2. Generate Share Links

```dart
import 'services/deep_link_service.dart';

// Generate a battle invite link
final battleLink = 'battleId123'.toBattleInviteLink();
// Result: https://app.flaire.io/battle/battleId123

// Generate a course share link
final courseLink = 'courseId456'.toCourseShareLink();
// Result: https://app.flaire.io/course/courseId456

// Generate a flashcard link with parameters
final flashcardLink = 'sessionId789'.toFlashcardLink(
  subject: 'Math',
  topic: 'Algebra',
);
// Result: https://app.flaire.io/flashcard/sessionId789?subject=Math&topic=Algebra
```

### 3. Share Links

```dart
import 'package:share_plus/share_plus.dart';

final link = 'battleId123'.toBattleInviteLink();
await Share.share(
  'Join my study battle! $link',
  subject: 'FLAIRE Battle Invite',
);
```

## Testing Deep Links

### Command Line Testing

```bash
# Android
adb shell am start -a android.intent.action.VIEW \
  -d "flaire://battle/testBattle123" \
  com.flaire.app

# iOS Simulator
xcrun simctl openurl booted "flaire://battle/testBattle123"
```

### Universal Link Testing

```bash
# Android
adb shell am start -a android.intent.action.VIEW \
  -d "https://app.flaire.io/battle/testBattle123" \
  com.flaire.app
```

## Troubleshooting

### iOS Universal Links Not Working

1. **Verify AASA file is accessible:**
   ```bash
   curl -I https://app.flaire.io/.well-known/apple-app-site-association
   ```

2. **Check Apple CDN cache:**
   - Apple caches AASA files. Changes may take 24-48 hours to propagate.
   - Use Apple's Search API to verify: https://app-site-association.cdn-apple.com/a/v1/app.flaire.io

3. **Verify Team ID and Bundle ID match**

### Android App Links Not Working

1. **Verify assetlinks.json:**
   ```bash
   curl https://app.flaire.io/.well-known/assetlinks.json
   ```

2. **Check Digital Asset Links API:**
   ```
   https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://app.flaire.io&relation=delegate_permission/common.handle_all_urls
   ```

3. **Verify SHA256 fingerprint matches your signing key**

### Custom Scheme Not Working

1. Ensure the scheme is lowercase (`flaire`, not `FLAIRE`)
2. Check that no other apps have registered the same scheme
3. Restart the device after reinstalling the app

## Security Considerations

1. **Validate all parameters** received via deep links
2. **Never expose sensitive data** in URLs
3. **Require authentication** for sensitive operations
4. **Log deep link activity** for security monitoring
5. **Sanitize user input** before using in navigation

## Related Files

- `lib/services/deep_link_service.dart` - Deep link initialization and listening
- `lib/services/deep_link_handler.dart` - Deep link routing and navigation
- `android/app/src/main/AndroidManifest.xml` - Android configuration
- `ios/Runner/Info.plist` - iOS URL schemes
- `ios/Runner/Runner.entitlements` - iOS Associated Domains
- `docs/apple-app-site-association` - AASA file template
- `docs/assetlinks.json` - Android asset links template
