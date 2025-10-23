# iOS Info.plist Analysis for FLAIRE App

**Date:** October 22, 2025  
**Current Status:** ❌ INCOMPLETE - Missing 10+ critical permissions

---

## 📊 Current State

### ✅ What You Have (3 permissions)
- ✅ `NSCameraUsageDescription` - Camera access
- ✅ `NSPhotoLibraryUsageDescription` - Photo library access
- ✅ `NSCalendarsUsageDescription` - Calendar access

### ❌ What's Missing (Based on Your App Features)

Based on your `pubspec.yaml` dependencies, your app uses:

1. **Speech Recognition & Audio** 🎤
   - `speech_to_text` package
   - `flutter_tts` package
   - `record` package
   - ❌ Missing: `NSMicrophoneUsageDescription`
   - ❌ Missing: `NSSpeechRecognitionUsageDescription`

2. **Location Services** 📍
   - `google_maps_flutter` package
   - ❌ Missing: `NSLocationWhenInUseUsageDescription`
   - ❌ Missing: `NSLocationAlwaysAndWhenInUseUsageDescription` (if needed)

3. **Google Sign-In & Gmail** 🔐
   - `google_sign_in` package
   - `googleapis` package
   - ❌ Missing: `CFBundleURLTypes` (OAuth URL schemes)
   - ❌ Missing: `REVERSED_CLIENT_ID` configuration

4. **Apple Sign-In** 🍎
   - `sign_in_with_apple` package
   - ❌ Missing: Apple Sign-In entitlements configuration

5. **Local Notifications** 🔔
   - `flutter_local_notifications` package
   - ⚠️ May need: User notification permissions

6. **File Access** 📁
   - `file_picker` package
   - `image_picker` package
   - ⚠️ May need: `NSPhotoLibraryAddUsageDescription`

7. **Background Modes** 🔄
   - `workmanager` package
   - ❌ Missing: Background modes configuration

8. **Contacts** (if Gmail integration uses)
   - ⚠️ May need: `NSContactsUsageDescription`

---

## 🚨 Critical Issues

### Issue 1: Google Sign-In Won't Work
**Impact:** HIGH - Gmail integration will fail  
**Missing:**
```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>com.googleusercontent.apps.YOUR-CLIENT-ID</string>
        </array>
    </dict>
</array>
```

### Issue 2: Speech Recognition Won't Work
**Impact:** HIGH - Voice features will fail  
**Missing:**
```xml
<key>NSMicrophoneUsageDescription</key>
<string>Description needed</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Description needed</string>
```

### Issue 3: Maps Won't Work
**Impact:** MEDIUM - Location features will fail  
**Missing:**
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Description needed</string>
```

### Issue 4: Background Tasks Won't Work
**Impact:** MEDIUM - Scheduled tasks will fail  
**Missing:**
```xml
<key>UIBackgroundModes</key>
<array>
    <string>fetch</string>
    <string>processing</string>
</array>
```

---

## ✅ Complete Info.plist Template

See the complete file below with all required permissions.

---

## 📝 Recommended Usage Descriptions

### Privacy-Focused Descriptions (User-Friendly)

**Camera:**
> "FLAIRE uses your camera for exam proctoring and scanning study materials with text recognition."

**Microphone:**
> "FLAIRE needs microphone access for voice commands, speech-to-text, and voice chat with the AI tutor."

**Speech Recognition:**
> "FLAIRE uses speech recognition to convert your voice into text for notes and AI interactions."

**Photo Library:**
> "FLAIRE needs access to your photo library to upload study materials, diagrams, and homework photos."

**Photo Library Add:**
> "FLAIRE can save generated flashcards, study guides, and AI-created images to your photo library."

**Calendar:**
> "FLAIRE needs calendar access to schedule study sessions, set exam reminders, and sync your timetable."

**Location (When In Use):**
> "FLAIRE uses your location to find nearby study groups, tutoring centers, and connect with local students."

**Contacts (if used):**
> "FLAIRE needs access to contacts to help you share study materials and invite friends to study groups."

**Face ID / Touch ID:**
> "FLAIRE uses Face ID to securely sign you in and protect your study data."

---

## 🔧 How to Fix

1. **Replace your current `Info.plist`** with the complete version (see below)
2. **Update `REVERSED_CLIENT_ID`** after downloading `GoogleService-Info.plist`
3. **Enable capabilities** in Xcode:
   - Sign In with Apple
   - Background Modes (if using push notifications)
   - Push Notifications
4. **Test all permissions** on a real device

---

## 🎯 Priority Levels

### 🔴 CRITICAL (App will crash without these)
1. Google Sign-In URL schemes (`CFBundleURLTypes`)
2. Microphone permission (for speech_to_text)
3. Speech recognition permission

### 🟡 HIGH (Features won't work)
4. Location permission (for maps)
5. Photo library add permission (for saving)
6. Background modes (for workmanager)

### 🟢 MEDIUM (Nice to have)
7. Face ID permission (for biometric auth)
8. Contacts permission (for sharing features)

---

## 📋 Checklist

Before submitting to App Store:

- [ ] All usage descriptions are user-friendly and clear
- [ ] No placeholder text like "This app needs..."
- [ ] Descriptions explain the actual benefit to users
- [ ] No technical jargon
- [ ] All permissions justify why they're needed
- [ ] Google Sign-In URL scheme configured
- [ ] GoogleService-Info.plist added to project
- [ ] Tested all features requiring permissions
- [ ] Privacy policy updated with all permissions
- [ ] App Store description mentions permission usage

---

## 🚀 Next Steps

1. **Immediate:** Replace Info.plist with complete version
2. **After downloading GoogleService-Info.plist:** Update `REVERSED_CLIENT_ID`
3. **Before testing:** Run `flutter clean && flutter pub get`
4. **Test on device:** Verify all permissions are requested correctly
5. **Before App Store:** Review all descriptions for clarity

---

**Status:** ❌ Incomplete - Needs immediate attention  
**Estimated Fix Time:** 15 minutes  
**Impact if not fixed:** Gmail, voice, maps, and background features won't work
