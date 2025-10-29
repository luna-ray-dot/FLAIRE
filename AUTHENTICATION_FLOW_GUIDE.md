# 🔐 Authentication Flow Guide

## Overview
This document explains how the FLAIRE app handles user authentication, email verification, onboarding, and navigation to ensure a secure and smooth user experience.

---

## 📋 Authentication Flow

### **1️⃣ First Time User (New Account)**

```
User Opens App
    ↓
AppNavigator checks AuthProvider
    ↓
Not Authenticated → Shows LoginScreen
    ↓
User clicks "Create Account"
    ↓
User fills signup form
    ↓
AuthService.signUpWithEmailAndPassword()
    ├─ Validates password strength (8+ chars, uppercase, lowercase, number, special char)
    ├─ Creates Firebase Auth account
    ├─ Sends email verification ✉️
    ├─ Creates Firestore user document
    └─ Logs security event
    ↓
Age Gate Screen (collects user age)
    ↓
Navigation: /email-verification
    ↓
EmailVerificationScreen
    ├─ Shows "Check your email" message
    ├─ Auto-checks verification every 3 seconds
    ├─ User clicks link in email
    ├─ Email verified ✅
    └─ AuthProvider.isEmailVerified → true
    ↓
AppNavigator detects email verified
    ↓
Checks onboardingCompleted → false
    ↓
Shows OptimizedOnboardingScreen
    ↓
User completes onboarding
    ↓
onboardingCompleted → true
    ↓
Navigation: Dashboard (MainNavigationWrapper)
```

---

### **2️⃣ Returning User (Email Verified, Onboarding Completed)**

```
User Opens App
    ↓
AppNavigator checks AuthProvider
    ↓
AuthProvider listens to Firebase Auth state
    ├─ User is authenticated ✅
    ├─ Email is verified ✅
    └─ Onboarding completed ✅
    ↓
Directly to Dashboard 🎯
```

---

### **3️⃣ User Login (After Creating Account)**

```
User opens app after signup
    ↓
AppNavigator checks auth state
    ├─ User authenticated ✅
    ├─ Email NOT verified ❌
    └─ Shows EmailVerificationScreen
    ↓
User verifies email
    ↓
AppNavigator detects verification
    ↓
Shows Onboarding (if not completed)
    OR
Dashboard (if onboarding done)
```

---

### **4️⃣ User Logs In (Existing Account)**

```
User at LoginScreen
    ↓
Enters email & password
    ↓
AuthService.signInWithEmailAndPassword()
    ├─ Checks account lockout (5 failed attempts = 15 min lock)
    ├─ Validates credentials
    ├─ Checks email verification ✉️
    │   └─ If NOT verified → Error: "Please verify your email"
    ├─ Successful login
    ├─ Clears failed attempts
    └─ Logs security event
    ↓
AuthProvider updates state
    ├─ isAuthenticated → true
    ├─ isEmailVerified → true
    └─ user data loaded
    ↓
AppNavigator checks onboarding
    ├─ If completed → Dashboard
    └─ If not → Onboarding
```

---

### **5️⃣ User Logs Out**

```
User clicks "Logout"
    ↓
AuthProvider.signOut()
    ├─ Logs security event
    ├─ Ends user session
    └─ Clears user data
    ↓
AppNavigator detects state change
    ↓
isAuthenticated → false
    ↓
Navigation: LoginScreen
```

---

## 🔒 Security Features

### **Email Verification**
- ✅ Required for all email/password signups
- ✅ Users cannot access app without verified email
- ✅ Prevents fake email accounts
- ✅ Auto-checks verification every 3 seconds
- ✅ Resend email with 60-second cooldown

### **Password Strength Validation**
- ✅ Minimum 8 characters
- ✅ At least 1 uppercase letter
- ✅ At least 1 lowercase letter
- ✅ At least 1 number
- ✅ At least 1 special character (!@#$&*~-_=+[]{}|;:,.<>?/)

### **Account Lockout (Brute Force Protection)**
- ✅ Tracks failed login attempts per email
- ✅ 5 failed attempts = 15-minute lockout
- ✅ Attempts expire after 1 hour
- ✅ Lockout cleared on successful login

### **Security Event Logging**
All authentication events are logged to Firestore `security_events` collection:
- `account_created` - New account registration
- `login_success` - Successful login
- `login_failed` - Failed login attempt
- `login_blocked_unverified` - Login blocked due to unverified email
- `password_reset_requested` - Password reset email sent
- `email_verification_sent` - Verification email sent
- `email_verification_resent` - Verification email resent
- `logout` - User signed out

---

## 📱 App Navigation States

### **AppNavigator Decision Tree**

```dart
if (isLoading) {
    → Show "Checking authentication..." screen
}
else if (!isAuthenticated) {
    → Show LoginScreen
}
else if (!isEmailVerified) {
    → Show EmailVerificationScreen  // 🔐 SECURITY CHECK
}
else if (!onboardingCompleted) {
    → Show OptimizedOnboardingScreen
}
else {
    → Show Dashboard (MainNavigationWrapper)
}
```

---

## 🔄 State Management

### **AuthProvider Properties**
```dart
User? user                  // Current user data from Firestore
bool isLoading              // True while checking auth state
bool isAuthenticated        // True if user is logged in
bool isEmailVerified        // True if email is verified
```

### **AuthProvider Methods**
```dart
// Authentication
signUp(email, password, displayName)
signIn(email, password)
signOut()

// Email Verification
sendEmailVerificationToUser()
checkEmailVerified()
resendEmailVerification()

// OAuth
signInWithGoogle()
signInWithApple()

// Password Reset
sendPasswordResetEmail(email)

// User Data
updateUserData(data)
refreshUser()
```

---

## 🎯 Key Implementation Files

### **Core Authentication**
- `lib/services/auth_service.dart` - Firebase Auth logic with security features
- `lib/providers/auth_provider.dart` - State management for auth
- `lib/app.dart` - AppNavigator routing logic

### **Auth Screens**
- `lib/screens/auth/login_screen.dart` - Login UI
- `lib/screens/auth/signup_screen.dart` - Signup UI
- `lib/screens/auth/email_verification_screen.dart` - Email verification UI
- `lib/screens/auth/forgot_password_screen.dart` - Password reset UI
- `lib/screens/auth/age_gate_screen.dart` - Age verification

### **Onboarding**
- `lib/screens/onboarding/optimized_onboarding_screen.dart`

### **Main App**
- `lib/widgets/navigation/main_navigation_wrapper.dart` - Dashboard/main UI

---

## ✅ Testing Scenarios

### **Test 1: New User Signup**
1. Open app → LoginScreen shown
2. Click "Create Account"
3. Fill form, submit
4. Age gate shown, select age
5. EmailVerificationScreen shown
6. Check email, click verification link
7. Email verified → Onboarding shown
8. Complete onboarding → Dashboard shown

### **Test 2: Unverified Email Login Attempt**
1. Create account (don't verify email)
2. Close app
3. Open app → LoginScreen shown
4. Login with credentials
5. Error: "Please verify your email before signing in"
6. Email verification required ❌

### **Test 3: Verified User App Restart**
1. User has verified email and completed onboarding
2. Close app completely
3. Open app
4. Directly to Dashboard ✅ (no login required)

### **Test 4: User Logout and Re-login**
1. User logged in at Dashboard
2. Click Logout
3. LoginScreen shown
4. Login with credentials
5. Directly to Dashboard ✅ (onboarding already done)

### **Test 5: Account Lockout**
1. Attempt login with wrong password 5 times
2. 6th attempt → Error: "Account locked for 15 minutes"
3. Wait 15 minutes or clear attempts
4. Login successful ✅

---

## 🚨 Important Notes

1. **Email Verification is Mandatory**
   - Users CANNOT access the app without verifying email
   - This prevents spam and fake accounts

2. **Onboarding is One-Time Only**
   - Once `onboardingCompleted = true`, user goes directly to Dashboard
   - Even after logout and re-login

3. **Auth State Persistence**
   - Firebase Auth automatically persists login state
   - App reopens → User still authenticated (if not signed out)

4. **Security Event Logging**
   - All auth events logged to Firestore
   - Useful for security monitoring and debugging

5. **Password Reset**
   - Sends Firebase Auth password reset email
   - Logs security event
   - User clicks link to reset password

---

## 🛠️ Configuration

### **Security Settings** (in `AuthService`)
```dart
static const int _maxLoginAttempts = 5;           // Max failed attempts
static const Duration _lockoutDuration = Duration(minutes: 15);  // Lockout time
```

### **Email Verification Timing** (in `EmailVerificationScreen`)
```dart
static const Duration _checkInterval = Duration(seconds: 3);     // Auto-check interval
static const Duration _resendCooldown = Duration(seconds: 60);   // Resend cooldown
```

---

## 📊 Database Structure

### **Firestore Users Collection**
```json
{
  "users/{userId}": {
    "email": "user@example.com",
    "displayName": "John Doe",
    "isEmailVerified": true,
    "onboardingCompleted": true,
    "createdAt": "2025-10-29T12:00:00Z",
    "lastLoginAt": "2025-10-29T14:30:00Z",
    "provider": "email",
    "isActive": true,
    "role": "student",
    "preferences": { ... },
    "statistics": { ... }
  }
}
```

### **Firestore Security Events Collection**
```json
{
  "security_events/{eventId}": {
    "userId": "userId or email",
    "eventType": "login_success",
    "details": "Successful login from email: user@example.com",
    "timestamp": "2025-10-29T14:30:00Z",
    "ipAddress": "unknown",
    "userAgent": "unknown"
  }
}
```

---

## 🎓 Summary

**The FLAIRE app ensures:**
- ✅ Secure authentication with strong passwords
- ✅ Email verification prevents fake accounts
- ✅ Onboarding shown only once
- ✅ Returning users go directly to Dashboard
- ✅ Logout returns to Login screen
- ✅ Re-login goes to Dashboard (not onboarding)
- ✅ Comprehensive security logging
- ✅ Account lockout prevents brute force attacks

**User Journey:**
1. First time: Login → Signup → Email Verification → Onboarding → Dashboard
2. Return visit: Dashboard (auto-login)
3. After logout: Login → Dashboard
