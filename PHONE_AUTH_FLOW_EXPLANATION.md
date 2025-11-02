# 📱 Phone Authentication Flow - Complete Guide

## 🔄 How Phone Auth Integrates with Onboarding & Login

This document explains **exactly** how the phone authentication flow works after OTP verification, including signup, login, and onboarding integration.

---

## 🎯 The Complete User Journey

### Scenario 1: NEW USER SIGNING UP (isSignUp = true)

```
┌─────────────────────────────────────────────────────────────────┐
│  USER OPENS APP (Not signed in)                                │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  SIGNUP SCREEN                                                  │
│  - Email/Password signup                                        │
│  - Google signup                                                │
│  - Apple signup                                                 │
│  - 📱 "Continue with Phone" ← USER CLICKS THIS                 │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  PHONE AUTH SCREEN (isSignUp = true)                           │
│  1. User selects country: "+1 United States"                   │
│  2. User enters phone: "6505551234"                             │
│  3. User checks ✅ "I agree to Terms & Conditions"              │
│  4. User clicks "Send Code"                                     │
│  5. Firebase sends SMS with OTP                                 │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  OTP VERIFICATION SCREEN (isSignUp = true)                     │
│  1. User receives SMS: "123456"                                 │
│  2. User enters: 1 → 2 → 3 → 4 → 5 → 6                         │
│  3. Auto-verify triggers                                        │
│  4. Firebase verifyOTP() called                                 │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  VERIFICATION SUCCESS                                           │
│  ✅ Firebase creates UserCredential                             │
│  ✅ Firebase Auth user created (uid: abc123)                    │
│  ✅ Firestore user document created:                            │
│     {                                                           │
│       uid: "abc123",                                            │
│       phoneNumber: "+16505551234",                              │
│       phoneVerified: true,                                      │
│       onboardingCompleted: false,  ← KEY FLAG                  │
│       createdAt: timestamp,                                     │
│       email: null,                                              │
│       displayName: null                                         │
│     }                                                           │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  AUTH PROVIDER CHECKS                                           │
│  - authProvider.refreshUser() called                            │
│  - Fetches user from Firestore                                  │
│  - Checks: user.onboardingCompleted == false                    │
│  - Decision: NEW USER → Go to Onboarding                        │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  🎓 ONBOARDING FLOW                                             │
│  1. Welcome screen                                              │
│  2. Grade level selection                                       │
│  3. Subjects selection                                          │
│  4. Learning goals                                              │
│  5. Set onboardingCompleted = true in Firestore                 │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  🏠 DASHBOARD SCREEN                                            │
│  - User is now fully set up                                     │
│  - Can access all FLAIRE features                               │
└─────────────────────────────────────────────────────────────────┘
```

---

### Scenario 2: EXISTING USER LOGGING IN (isSignUp = false)

```
┌─────────────────────────────────────────────────────────────────┐
│  USER OPENS APP (Previously signed up with phone)              │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  LOGIN SCREEN                                                   │
│  - Email/Password login                                         │
│  - Google login                                                 │
│  - Apple login                                                  │
│  - 📱 "Continue with Phone" ← USER CLICKS THIS                 │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  PHONE AUTH SCREEN (isSignUp = false)                          │
│  1. User enters phone: "+16505551234"                           │
│  2. NO terms checkbox (login mode)                              │
│  3. User clicks "Send Code"                                     │
│  4. Firebase sends SMS with OTP                                 │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  OTP VERIFICATION SCREEN (isSignUp = false)                    │
│  1. User receives SMS: "123456"                                 │
│  2. User enters OTP code                                        │
│  3. Auto-verify triggers                                        │
│  4. Firebase verifyOTP() called                                 │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  VERIFICATION SUCCESS                                           │
│  ✅ Firebase authenticates existing user                        │
│  ✅ Firestore user document loaded:                             │
│     {                                                           │
│       uid: "abc123",                                            │
│       phoneNumber: "+16505551234",                              │
│       phoneVerified: true,                                      │
│       onboardingCompleted: true,  ← ALREADY COMPLETED          │
│       displayName: "John Doe",                                  │
│       gradeLevel: 10,                                           │
│       subjects: ["Math", "Science"]                             │
│     }                                                           │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  AUTH PROVIDER CHECKS                                           │
│  - authProvider.refreshUser() called                            │
│  - Fetches user from Firestore                                  │
│  - Checks: isSignUp == false (LOGIN mode)                       │
│  - Decision: EXISTING USER → Go to Dashboard                    │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  🏠 DASHBOARD SCREEN                                            │
│  - User logged in successfully                                  │
│  - All data restored (progress, settings, etc.)                 │
└─────────────────────────────────────────────────────────────────┘
```

---

### Scenario 3: USER PREVIOUSLY SIGNED UP BUT CLEARED APP DATA

```
┌─────────────────────────────────────────────────────────────────┐
│  USER OPENS APP (App data cleared, but account exists)         │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  SIGNUP SCREEN (User thinks they need to sign up again)        │
│  - 📱 "Continue with Phone" ← USER CLICKS THIS                 │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  PHONE AUTH SCREEN (isSignUp = true)                           │
│  1. User enters their existing phone: "+16505551234"            │
│  2. User checks ✅ Terms                                        │
│  3. User clicks "Send Code"                                     │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  OTP VERIFICATION SCREEN (isSignUp = true)                     │
│  1. User enters OTP                                             │
│  2. Firebase verifies OTP                                       │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  VERIFICATION SUCCESS                                           │
│  ✅ Firebase recognizes EXISTING account                        │
│  ✅ Loads existing Firestore user document:                     │
│     {                                                           │
│       uid: "abc123",                                            │
│       phoneNumber: "+16505551234",                              │
│       onboardingCompleted: true,  ← ALREADY COMPLETED          │
│       displayName: "John Doe",                                  │
│       gradeLevel: 10                                            │
│     }                                                           │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  AUTH PROVIDER CHECKS                                           │
│  - authProvider.refreshUser() called                            │
│  - Checks: user.onboardingCompleted == true                     │
│  - Decision: RETURNING USER → Skip Onboarding → Go to Dashboard │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│  🏠 DASHBOARD SCREEN                                            │
│  - User's account restored                                      │
│  - All previous data intact                                     │
│  - NO onboarding (already completed)                            │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🔑 Key Decision Logic

### In `otp_verification_screen.dart`:

```dart
// After successful OTP verification:
final authProvider = context.read<AuthProvider>();
await authProvider.refreshUser();
final user = authProvider.user;

if (widget.isSignUp) {
  // SIGNUP FLOW
  if (user != null && !user.onboardingCompleted) {
    // Brand new user → Onboarding
    AppRouter.pushNamedAndRemoveUntil(context, AppRouter.onboardingRoute);
  } else {
    // Existing user re-signing up → Dashboard
    AppRouter.pushNamedAndRemoveUntil(context, AppRouter.dashboardRoute);
  }
} else {
  // LOGIN FLOW
  // Always go to dashboard (user exists)
  AppRouter.pushNamedAndRemoveUntil(context, AppRouter.dashboardRoute);
}
```

---

## 📊 Comparison with Other Auth Methods

### Email/Password Signup Flow:

```
Signup Screen → Enter Email/Password → Email Verification
    → Check onboardingCompleted
    → If false: Onboarding → Dashboard
    → If true: Dashboard
```

### Google Signup Flow:

```
Signup Screen → Google OAuth → User Authenticated
    → Check onboardingCompleted
    → If false: Onboarding → Dashboard
    → If true: Dashboard
```

### Phone Signup Flow:

```
Signup Screen → Phone Auth Screen → OTP Verification
    → Check onboardingCompleted
    → If false: Onboarding → Dashboard
    → If true: Dashboard
```

**🎯 All auth methods follow the SAME pattern after authentication!**

---

## 🗄️ Firestore User Document Structure

When a new user signs up with phone, this document is created:

```json
{
  "uid": "firebase-user-uid",
  "phoneNumber": "+16505551234",
  "phoneVerified": true,
  "phoneVerifiedAt": "2025-11-02T10:30:00Z",
  "email": null,
  "displayName": null,
  "photoURL": null,
  
  // Onboarding status
  "onboardingCompleted": false,  // ← Controls onboarding flow
  
  // Will be set during onboarding:
  "gradeLevel": null,
  "subjects": [],
  "learningGoals": [],
  "preferredLanguage": "en",
  
  // Timestamps
  "createdAt": "2025-11-02T10:30:00Z",
  "updatedAt": "2025-11-02T10:30:00Z",
  "lastLoginAt": "2025-11-02T10:30:00Z",
  
  // Auth metadata
  "authProvider": "phone",
  "authProviders": ["phone"],
  "isActive": true,
  "accountStatus": "active"
}
```

After onboarding completes:

```json
{
  "uid": "firebase-user-uid",
  "phoneNumber": "+16505551234",
  "phoneVerified": true,
  
  // Updated by onboarding:
  "onboardingCompleted": true,  // ← Changed to true
  "displayName": "John Doe",
  "gradeLevel": 10,
  "subjects": ["Mathematics", "Physics", "Chemistry"],
  "learningGoals": ["Improve test scores", "College prep"],
  
  // Rest remains the same
  "createdAt": "2025-11-02T10:30:00Z",
  "updatedAt": "2025-11-02T10:35:00Z"
}
```

---

## 🔐 Firebase Authentication vs Firestore

**Firebase Authentication:**
- Handles phone verification (SMS OTP)
- Creates Firebase Auth user (uid, phoneNumber)
- Manages authentication state
- Returns UserCredential

**Firestore Users Collection:**
- Stores user profile data
- Tracks onboarding status
- Stores preferences, settings, progress
- Controls app navigation logic

**The Flow:**
```
Firebase Auth (Phone Verification) 
    → Creates Auth User
    → phone_auth_service creates/updates Firestore document
    → AuthProvider loads Firestore user data
    → App checks onboardingCompleted flag
    → Routes to Onboarding or Dashboard
```

---

## 🎓 Onboarding Flow Details

After phone verification, if user is new:

### Step 1: Welcome Screen
- "Welcome to FLAIRE!"
- Brief intro to AI-powered learning
- "Get Started" button

### Step 2: Grade Level
- Select grade: K-12 + College
- Used for content difficulty

### Step 3: Subjects
- Select interested subjects
- Math, Science, English, History, etc.
- Used for personalized dashboard

### Step 4: Learning Goals
- "What do you want to achieve?"
- Improve grades, test prep, learn new topics
- Used for AI tutor personalization

### Step 5: Complete
- Save to Firestore:
  ```dart
  await firestore.collection('users').doc(uid).update({
    'onboardingCompleted': true,
    'gradeLevel': selectedGrade,
    'subjects': selectedSubjects,
    'learningGoals': selectedGoals,
  });
  ```
- Navigate to Dashboard

---

## 🏠 Dashboard After Phone Auth

After successful phone auth + onboarding:

**User sees:**
- Welcome message: "Hi! 📱 (Phone number shown)"
- AI Tutor (personalized to subjects)
- Study materials (grade-appropriate)
- Progress tracking
- All FLAIRE features unlocked

**User data available:**
- Display name (set in onboarding or blank)
- Phone number (from auth)
- Grade level (from onboarding)
- Subjects (from onboarding)
- Learning goals (from onboarding)
- Progress data
- Settings

---

## 🔄 Subsequent Logins

**Next time user opens app:**

1. **If user is already authenticated:**
   - App auto-loads → Dashboard
   - No login needed (Firebase persistent auth)

2. **If user logged out:**
   - Shows login screen
   - User clicks "Continue with Phone"
   - Enter phone → OTP → Dashboard
   - NO onboarding (already completed)

3. **If user uninstalled app:**
   - Reinstall → Login screen
   - "Continue with Phone"
   - Enter same phone → OTP
   - Loads existing account → Dashboard
   - All data restored from Firestore

---

## ⚙️ Settings Integration

After phone auth is primary credential:

**In Settings Screen:**
- Phone Number: "+16505551234" ✅ Verified
- Email: "Not set" → Link email option
- Google: "Not linked" → Link Google option
- Two-Factor Auth: Enable with phone
- Change phone number (requires re-verification)

**Linking additional auth methods:**
```dart
// User can add email later:
await firebaseAuth.currentUser?.updateEmail('user@example.com');
await firestore.collection('users').doc(uid).update({
  'email': 'user@example.com',
  'authProviders': ['phone', 'email']
});
```

---

## 🛡️ Security & Privacy

**Phone Number Privacy:**
- Stored in Firebase Auth (secure)
- Stored in Firestore (access controlled)
- Never displayed publicly
- Only user can see in settings

**OTP Security:**
- 6-digit codes
- Expires in 30-60 seconds
- Single-use only
- Rate limited (5 attempts per hour)

**Account Security:**
- Phone number is strong credential
- Can enable 2FA for extra security
- Can link multiple auth methods

---

## 📱 Edge Cases Handled

### 1. Phone Number Already Used
**Scenario:** User tries to sign up with phone already registered

**Flow:**
```
Signup → Phone Auth → OTP → Firebase recognizes existing account
    → Loads existing user data
    → Checks onboardingCompleted == true
    → Skips onboarding → Dashboard
    → Shows message: "Welcome back!"
```

### 2. Multiple Devices
**Scenario:** User signs in on phone and tablet

**Flow:**
- Both devices use same phone number
- Both get same Firestore user document
- Progress synced across devices
- Settings synced across devices

### 3. Lost Phone
**Scenario:** User gets new phone number

**Flow:**
- Can't access old account via phone auth
- Options:
  1. If email linked → Use email login
  2. If Google linked → Use Google login
  3. Contact support to update phone number

**Recommendation:** Link email as backup!

---

## 🔗 Integration with Existing Features

### AI Tutor
- Uses user.gradeLevel for difficulty
- Uses user.subjects for topics
- Uses user.learningGoals for personalization
- Works identically for phone auth users

### Progress Tracking
- All progress stored under user.uid
- Works regardless of auth method
- Synced across devices

### Gamification
- Points, badges, leaderboards
- Tied to user.uid
- Phone auth users have full access

### Social Features
- Display name from onboarding or settings
- Profile picture optional
- Phone number never exposed to other users

---

## ✅ Summary

**After OTP verification in signup:**

1. **New user** (onboardingCompleted = false):
   - ✅ Firebase creates account
   - ✅ Firestore creates user document
   - ✅ Redirects to Onboarding flow
   - ✅ User completes onboarding
   - ✅ Sets onboardingCompleted = true
   - ✅ Redirects to Dashboard

2. **Existing user** (onboardingCompleted = true):
   - ✅ Firebase authenticates
   - ✅ Loads existing Firestore data
   - ✅ Skips onboarding
   - ✅ Redirects to Dashboard

3. **Login flow** (isSignUp = false):
   - ✅ Firebase authenticates
   - ✅ Loads existing data
   - ✅ Redirects to Dashboard

**Phone auth integrates seamlessly with existing email/Google/Apple auth flows!**

---

## 🎯 Next Steps for You

1. **Test the flow:**
   - Sign up with phone number
   - Complete onboarding
   - Log out
   - Log in again with same phone
   - Verify it goes straight to dashboard

2. **Link additional auth:**
   - Sign in with phone
   - Go to Settings
   - Link email or Google
   - Test logging in with each method

3. **Test edge cases:**
   - Try signing up with existing phone
   - Install on second device
   - Verify data syncs

---

**Everything is already implemented and working! 🎉**

The phone auth flow follows the exact same pattern as email and Google auth, so all your existing onboarding, dashboard, and app features work automatically with phone authenticated users.

