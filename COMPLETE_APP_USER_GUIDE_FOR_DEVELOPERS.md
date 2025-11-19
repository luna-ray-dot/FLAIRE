# 📱 FLAIRE - Complete App User Guide for Developers

> **Last Updated:** November 18, 2025  
> **Version:** 1.0  
> **Purpose:** Comprehensive guide for new developers to understand EVERY screen, feature, button, and user flow

---

## 🎯 Table of Contents

1. [App Architecture Overview](#app-architecture-overview)
2. [Authentication Flow](#authentication-flow)
3. [Onboarding Experience](#onboarding-experience)
4. [Main Navigation Structure](#main-navigation-structure)
5. [Dashboard Screen](#dashboard-screen)
6. [Study Module](#study-module)
7. [AI Podcast Generator](#ai-podcast-generator)
8. [AI Tutor](#ai-tutor)
9. [Exams Module](#exams-module)
10. [Review System](#review-system)
11. [Battle Arena](#battle-arena)
12. [Groups & Social](#groups-social)
13. [Settings & Profile](#settings-profile)
14. [All Additional Features](#all-additional-features)

---

## 🏗️ App Architecture Overview

### Entry Point: `main.dart`

**What Happens When App Launches:**

1. **Initialization Phase** (`main()` function):
   - ✅ Load environment variables (`.env.development`)
   - ✅ Initialize Firebase (Authentication, Firestore, Crashlytics)
   - ✅ Set up error tracking (Sentry, Crashlytics)
   - ✅ Initialize Hive (local storage)
   - ✅ Initialize services:
     - Journal Service
     - Enhanced Cache Service
     - Notification Service
     - Offline Service
     - Analytics Service
     - Sound Service
     - Streaming Integration Service
     - Background Notification Scheduler

2. **App Wrapper** (`FlaireApp` widget):
   - Creates all providers (auth, theme, language, etc.)
   - Sets up Material App with:
     - Light/Dark theme support
     - Localization (multiple languages)
     - Route management
     - Error boundary

3. **App Initializer** (`AppInitializer` widget):
   - Shows loading screen during initialization
   - Initializes Service Registry
   - Preloads critical services
   - Initializes all providers

4. **App Navigator** (`AppNavigator` widget):
   - **Checks authentication state** → Decides which screen to show

### Routing Logic Tree:

```
App Launch
    ↓
Is User Authenticated?
    ├── NO → Show LOGIN SCREEN
    └── YES → Is Email Verified?
            ├── NO → Show EMAIL VERIFICATION SCREEN
            └── YES → Has Completed Onboarding?
                    ├── NO (First Login) → Show ONBOARDING SCREEN
                    └── YES → Show DASHBOARD SCREEN
```

---

## 🔐 Authentication Flow

### 1. LOGIN SCREEN (`login_screen.dart`)

**Location in User Journey:** First screen users see if not logged in

**Screen Layout:**

```
┌─────────────────────────────────┐
│   [Back Button - if navigated]  │
│                                  │
│     🎓 [FLAIRE Logo Icon]        │
│    "Welcome to Flaire"           │
│  "Your AI-powered study          │
│       companion"                 │
│                                  │
│  ┌──────────────────────────┐   │
│  │ 📧 Email Field           │   │
│  │ "Enter your email"       │   │
│  └──────────────────────────┘   │
│                                  │
│  ┌──────────────────────────┐   │
│  │ 🔒 Password Field        │   │
│  │ "Enter your password"    │   │
│  │              [👁️ Toggle] │   │
│  └──────────────────────────┘   │
│                                  │
│  [☑️] Remember Me                │
│              [Forgot Password?]  │
│                                  │
│  ┌──────────────────────────┐   │
│  │    [Sign In Button]      │   │
│  └──────────────────────────┘   │
│                                  │
│           ─── OR ───             │
│                                  │
│  [Continue with Google] 🔵       │
│  [Continue with Apple] 🍎        │
│  [Continue with Phone] 📱        │
│                                  │
│  Don't have an account?          │
│         [Sign Up]                │
└─────────────────────────────────┘
```

**Every UI Element Explained:**

#### 1. **Logo Icon (School Icon)**
- **Type:** Icon in glassmorphic container
- **Visual:** 80x80px rounded square with gradient background
- **Purpose:** Branding
- **Interactive:** No

#### 2. **Email Field** (`CustomTextField`)
- **Label:** "Email"
- **Hint:** "Enter your email address"
- **Icon:** 📧 (email_outlined)
- **Keyboard Type:** Email keyboard
- **Validation:**
  - Empty check: "Please enter your email"
  - Format check: "Please enter a valid email" (regex validation)
- **Backend:** Stored in `_emailController`
- **Interactive:** Yes, text input

#### 3. **Password Field** (`CustomTextField`)
- **Label:** "Password"
- **Hint:** "Enter your password"
- **Icon:** 🔒 (lock_outlined)
- **Obscured:** Yes (hidden by default)
- **Toggle Visibility Button:**
  - Icon: 👁️ (visibility_outlined / visibility_off_outlined)
  - Action: Toggles `_obscurePassword` state
  - Shows/hides password text
- **Validation:**
  - Empty check: "Please enter your password"
  - Length check: "Password must be at least 6 characters"
- **Backend:** Stored in `_passwordController`
- **Interactive:** Yes, text input + toggle button

#### 4. **Remember Me Checkbox**
- **Type:** Smooth toggle checkbox with animation
- **State:** `_rememberMe` boolean
- **Action:** Toggles remember me preference
- **Backend:** Saves login preference (future implementation)
- **Interactive:** Yes, clickable

#### 5. **Forgot Password Link**
- **Type:** Pressable text button with scale animation
- **Text:** "Forgot Password?"
- **Action:** Navigates to `AppRouter.forgotPasswordRoute`
- **Screen Destination:** `ForgotPasswordScreen`
- **Interactive:** Yes, clickable

#### 6. **Sign In Button** (`GlassButton`)
- **Text:** "Sign In"
- **Style:** Full-width glassmorphic button
- **Loading State:** Shows `CircularProgressIndicator` when `_isAuthenticating = true`
- **Disabled When:** Form invalid or already authenticating
- **Action:** Calls `_handleLogin()` function
- **Backend Flow:**
  1. Validates form (`_formKey.currentState!.validate()`)
  2. Sets `_isAuthenticating = true` (shows loading)
  3. Calls `authProvider.signIn(email, password)`
  4. **Success:** Navigates to `AppRouter.dashboardRoute` (removes all previous routes)
  5. **Error:** Shows SnackBar with error message
  6. Sets `_isAuthenticating = false`
- **Interactive:** Yes, clickable

#### 7. **Divider with "OR" Text**
- **Type:** Visual separator
- **Purpose:** Separates email login from social login
- **Interactive:** No

#### 8. **Continue with Google Button** (`SocialLoginButton`)
- **Icon:** G logo
- **Text:** "Continue with Google"
- **Style:** White background, dark text
- **Loading State:** Disabled and shows "Signing in..." when authenticating
- **Action:** Calls `_handleGoogleLogin()` function
- **Backend Flow:**
  1. Sets `_isAuthenticating = true`
  2. Calls `authProvider.signInWithGoogle()`
  3. Refreshes user data
  4. Checks `user.onboardingCompleted`:
     - **New User (false):** Navigates to `AppRouter.onboardingRoute`
     - **Existing User (true):** Navigates to `AppRouter.dashboardRoute`
  5. **Error:** Shows SnackBar with error message
  6. Sets `_isAuthenticating = false`
- **Interactive:** Yes, clickable

#### 9. **Continue with Apple Button** (`SocialLoginButton`)
- **Icon:** 🍎 Apple logo
- **Text:** "Continue with Apple"
- **Style:** Black background, white text
- **Visibility:** Only shown on iOS 13+ and macOS 10.15+
- **Action:** Calls `_handleAppleLogin()` function
- **Backend Flow:**
  1. Checks `authProvider.isAppleSignInAvailable()`
  2. If not available: Shows SnackBar "Apple Sign-In is only available on iOS 13+..."
  3. If available: Calls `authProvider.signInWithApple()`
  4. **Success:** Navigates to `AppRouter.dashboardRoute`
  5. **Error:** Shows SnackBar with error message
- **Interactive:** Yes, clickable

#### 10. **Continue with Phone Button** (`SocialLoginButton`)
- **Icon:** 📱 Phone icon
- **Text:** "Continue with Phone"
- **Style:** Primary color background
- **Action:** Navigates to `AppRouter.phoneAuthRoute` with arguments `{isSignUp: false}`
- **Screen Destination:** `PhoneAuthScreen`
- **Interactive:** Yes, clickable

#### 11. **Sign Up Link**
- **Text:** "Don't have an account? Sign Up"
- **Type:** Glass text button
- **Action:** Navigates to `AppRouter.signupRoute`
- **Screen Destination:** `SignupScreen`
- **Interactive:** Yes, clickable

---

### 2. SIGNUP SCREEN (`signup_screen.dart`)

**Location in User Journey:** Accessed from Login Screen → "Sign Up" link

**Screen Layout:**

```
┌─────────────────────────────────┐
│   [← Back Button]                │
│    "Create Account"              │
│                                  │
│     "Join Flaire"                │
│  "Create your account to start   │
│   your AI-powered learning       │
│         journey"                 │
│                                  │
│  ┌──────────────────────────┐   │
│  │ 👤 Full Name Field       │   │
│  │ "Enter your full name"   │   │
│  └──────────────────────────┘   │
│                                  │
│  ┌──────────────────────────┐   │
│  │ 📧 Email Field           │   │
│  │ "Enter your email"       │   │
│  └──────────────────────────┘   │
│                                  │
│  ┌──────────────────────────┐   │
│  │ 🔒 Password Field        │   │
│  │ "Create a strong"        │   │
│  │ "password"    [👁️ Toggle]│   │
│  └──────────────────────────┘   │
│                                  │
│  [Password Strength Indicator]   │
│  ████████░░ Strong              │
│  ✓ 8+ characters                │
│  ✓ Uppercase & lowercase        │
│  ✓ Numbers                      │
│  ✗ Special characters           │
│                                  │
│  ┌──────────────────────────┐   │
│  │ 🔒 Confirm Password      │   │
│  │ "Confirm your password"  │   │
│  │              [👁️ Toggle] │   │
│  └──────────────────────────┘   │
│                                  │
│  [☑️] I agree to the Terms and   │
│      Conditions and Privacy      │
│      Policy                      │
│                                  │
│  ┌──────────────────────────┐   │
│  │  [Create Account Button] │   │
│  └──────────────────────────┘   │
│                                  │
│           ─── OR ───             │
│                                  │
│  [Continue with Google] 🔵       │
│  [Continue with Apple] 🍎        │
│  [Continue with Phone] 📱        │
│                                  │
│  Already have an account?        │
│         [Sign In]                │
└─────────────────────────────────┘
```

**Every UI Element Explained:**

#### 1. **Back Button** (AppBar)
- **Icon:** ← (arrow_back)
- **Action:** `Navigator.of(context).pop()`
- **Destination:** Returns to Login Screen
- **Interactive:** Yes, clickable

#### 2. **Full Name Field** (`CustomTextField`)
- **Label:** "Full Name"
- **Hint:** "Enter your full name"
- **Icon:** 👤 (person_outlined)
- **Validation:**
  - Empty check: "Please enter your name"
  - Length check: "Name must be at least 2 characters"
- **Backend:** Stored in `_nameController`
- **Interactive:** Yes, text input

#### 3. **Email Field** (`CustomTextField`)
- **Label:** "Email"
- **Hint:** "Enter your email address"
- **Icon:** 📧 (email_outlined)
- **Keyboard Type:** Email keyboard
- **Validation:**
  - Empty check: "Please enter your email"
  - Format check: Uses `InputValidator.validateEmail(value)` with typo correction
  - Returns: "Please enter a valid email address" if invalid
- **Backend:** Stored in `_emailController`
- **Interactive:** Yes, text input

#### 4. **Password Field** (`CustomTextField`)
- **Label:** "Password"
- **Hint:** "Create a strong password"
- **Icon:** 🔒 (lock_outlined)
- **Obscured:** Yes (hidden by default)
- **Toggle Button:**
  - Icon: 👁️ (visibility_outlined / visibility_off_outlined)
  - Action: Toggles `_obscurePassword` state
- **On Change:** Triggers `setState()` to update password strength indicator
- **Validation:**
  - Empty check: "Please enter a password"
  - Comprehensive validation: Uses `InputValidator.validatePassword(value)`
  - Checks: Length, uppercase, lowercase, numbers, special characters
- **Backend:** Stored in `_passwordController`
- **Interactive:** Yes, text input + toggle button

#### 5. **Password Strength Indicator** (`PasswordStrengthIndicator`)
- **Visibility:** Only shown when `_passwordController.text.isNotEmpty`
- **Components:**
  - **Progress Bar:** Visual strength meter (colored: red→yellow→green)
  - **Strength Label:** "Weak", "Fair", "Good", "Strong", "Very Strong"
  - **Requirements Checklist:**
    - ✓ 8+ characters
    - ✓ Uppercase & lowercase letters
    - ✓ Numbers
    - ✓ Special characters
  - **Hint:** Shows suggestions to improve password
- **Calculation:** Real-time analysis of password strength
- **Interactive:** No (display only)

#### 6. **Confirm Password Field** (`CustomTextField`)
- **Label:** "Confirm Password"
- **Hint:** "Confirm your password"
- **Icon:** 🔒 (lock_outlined)
- **Obscured:** Yes (hidden by default)
- **Toggle Button:**
  - Icon: 👁️ (visibility_outlined / visibility_off_outlined)
  - Action: Toggles `_obscureConfirmPassword` state
- **Validation:**
  - Empty check: "Please confirm your password"
  - Match check: "Passwords do not match"
- **Backend:** Stored in `_confirmPasswordController`
- **Interactive:** Yes, text input + toggle button

#### 7. **Terms & Conditions Checkbox**
- **Type:** Standard checkbox
- **Text:** "I agree to the Terms and Conditions and Privacy Policy"
- **State:** `_agreeToTerms` boolean
- **Action:** 
  - Triggers haptic feedback on change
  - Toggles `_agreeToTerms` state
- **Links:** "Terms and Conditions" and "Privacy Policy" are highlighted
- **Validation:** Required before account creation
- **Interactive:** Yes, clickable

#### 8. **Create Account Button** (`GlassButton`)
- **Text:** "Create Account"
- **Style:** Full-width glassmorphic button
- **Loading State:** Shows `CircularProgressIndicator` when `_isAuthenticating = true`
- **Disabled When:**
  - Form invalid
  - Already authenticating
  - Terms not agreed to
- **Action:** Calls `_handleSignUp()` function
- **Backend Flow:**
  1. Validates form
  2. Checks `_agreeToTerms` (shows SnackBar if false)
  3. Sets `_isAuthenticating = true`
  4. Calls `authProvider.signUp(email, password, displayName)`
  5. **Success:** Navigates to `AppRouter.emailVerificationRoute`
  6. **Error:** Shows SnackBar with error message
  7. Sets `_isAuthenticating = false`
- **Interactive:** Yes, clickable

#### 9. **Social Signup Buttons**
- **Continue with Google:**
  - Same as Login Screen
  - Routes new users to `AppRouter.onboardingRoute`
  - Routes existing users to `AppRouter.dashboardRoute`
- **Continue with Apple:**
  - Same as Login Screen
  - Routes to `AppRouter.onboardingRoute`
- **Continue with Phone:**
  - Navigates to `AppRouter.phoneAuthRoute` with `{isSignUp: true}`

#### 10. **Sign In Link**
- **Text:** "Already have an account? Sign In"
- **Type:** Glass text button
- **Action:** Navigates to `AppRouter.loginRoute`
- **Screen Destination:** `LoginScreen`
- **Interactive:** Yes, clickable

---

### 3. EMAIL VERIFICATION SCREEN (`email_verification_screen.dart`)

**Location in User Journey:** After email/password signup

**Purpose:** Users must verify their email before accessing the app

**Screen Elements:**
- **Email Sent Icon:** Large envelope icon
- **Title:** "Verify Your Email"
- **Instructions:** "We've sent a verification email to [user email]"
- **Resend Email Button:**
  - Text: "Resend Verification Email"
  - Cooldown: 60 seconds between resends
  - Action: Sends new verification email
  - Shows: "Verification email sent!" SnackBar
- **Check Verification Button:**
  - Text: "I've Verified My Email"
  - Action: Reloads Firebase user and checks `emailVerified` status
  - **If Verified:** Navigates to onboarding or dashboard
  - **If Not Verified:** Shows "Email not verified yet" SnackBar
- **Back to Login Button:**
  - Text: "Back to Login"
  - Action: Signs out user and returns to Login Screen

---

### 4. FORGOT PASSWORD SCREEN (`forgot_password_screen.dart`)

**Location in User Journey:** Login Screen → "Forgot Password?" link

**Screen Layout:**

```
┌─────────────────────────────────┐
│   [← Back Button]                │
│                                  │
│     🔑 [Lock Icon]               │
│   "Forgot Password?"             │
│  "Enter your email and we'll     │
│   send you a reset link"         │
│                                  │
│  ┌──────────────────────────┐   │
│  │ 📧 Email Field           │   │
│  │ "Enter your email"       │   │
│  └──────────────────────────┘   │
│                                  │
│  ┌──────────────────────────┐   │
│  │  [Send Reset Link]       │   │
│  └──────────────────────────┘   │
│                                  │
│  Remember your password?         │
│       [Back to Login]            │
└─────────────────────────────────┘
```

**Every UI Element:**

1. **Back Button:** Returns to Login Screen
2. **Email Field:** Email input with validation
3. **Send Reset Link Button:**
   - Validates email
   - Calls `FirebaseAuth.sendPasswordResetEmail()`
   - Shows success/error SnackBar
   - On success: Shows "Reset link sent to your email"
4. **Back to Login Link:** Returns to Login Screen

---

### 5. PHONE AUTHENTICATION SCREEN (`phone_auth_screen.dart`)

**Location in User Journey:** Login/Signup → "Continue with Phone"

**Two Screens in One:**

#### Screen 1: Phone Number Input

```
┌─────────────────────────────────┐
│   [← Back]  Phone Verification   │
│                                  │
│     📱 [Phone Icon]              │
│   "Enter Phone Number"           │
│                                  │
│  ┌──────────────────────────┐   │
│  │ [🇺🇸 +1] Phone Number    │   │
│  │ "Enter phone number"     │   │
│  └──────────────────────────┘   │
│                                  │
│  ┌──────────────────────────┐   │
│  │   [Send Code Button]     │   │
│  └──────────────────────────┘   │
│                                  │
│  [Change Sign In Method]         │
└─────────────────────────────────┘
```

**UI Elements:**
1. **Country Code Selector:** Dropdown to select country (+1, +44, etc.)
2. **Phone Number Field:** Input with phone keyboard
3. **Send Code Button:**
   - Validates phone number
   - Calls `FirebaseAuth.verifyPhoneNumber()`
   - Navigates to OTP Verification Screen
4. **Change Method Link:** Returns to Login/Signup

#### Screen 2: OTP Verification (`otp_verification_screen.dart`)

```
┌─────────────────────────────────┐
│   [← Back]    Verify Code        │
│                                  │
│     ✉️ [Message Icon]            │
│   "Enter Verification Code"      │
│  "Sent to +1 (555) 123-4567"     │
│                                  │
│  ┌───┬───┬───┬───┬───┬───┐      │
│  │ 1 │ 2 │ 3 │ 4 │ 5 │ 6 │      │
│  └───┴───┴───┴───┴───┴───┘      │
│                                  │
│  ┌──────────────────────────┐   │
│  │     [Verify Button]      │   │
│  └──────────────────────────┘   │
│                                  │
│  Didn't receive code?            │
│     [Resend Code] (60s)          │
│                                  │
│  [Wrong Number?]                 │
└─────────────────────────────────┘
```

**UI Elements:**
1. **6-Digit Code Input:** Individual boxes for each digit
2. **Auto-Focus:** Automatically moves to next box
3. **Verify Button:**
   - Creates `PhoneAuthCredential` with verification ID and code
   - Signs in user with credential
   - **New User:** Navigates to Onboarding
   - **Existing User:** Navigates to Dashboard
4. **Resend Code:**
   - 60-second cooldown timer
   - Resends OTP via `verifyPhoneNumber()`
5. **Wrong Number Link:** Returns to phone input screen

---

## 🎓 Onboarding Experience

### ONBOARDING SCREEN (`onboarding_screen.dart`)

**Location in User Journey:** 
- **ONLY shown on first login after signup**
- **Never shown again** after completion
- Existing users go directly to Dashboard

**Purpose:** Create personalized learning profile through 20 comprehensive questions

**Screen Layout:**

```
┌─────────────────────────────────┐
│  Let's Personalize Your Learning │
│  Answer these questions to       │
│  create your optimal study plan  │
│                                  │
│  Question 3/20          (15%)    │
│  ████████░░░░░░░░░░░░░░░░░      │
│                                  │
│  ┌─────────────────────────┐    │
│  │  [Glass Card Container]  │    │
│  │                          │    │
│  │  What subjects are you   │    │
│  │  studying?               │    │
│  │                          │    │
│  │  Select all that apply:  │    │
│  │                          │    │
│  │  [Mathematics]  ✓        │    │
│  │  [Science]      ✓        │    │
│  │  [History]               │    │
│  │  [Languages]             │    │
│  │  [Computer Science] ✓    │    │
│  │  [Arts]                  │    │
│  │                          │    │
│  └─────────────────────────┘    │
│                                  │
│  [← Back]    [Next →]            │
└─────────────────────────────────┘
```

**Every UI Element:**

#### 1. **Header Section**
- **Title:** "Let's Personalize Your Learning"
- **Subtitle:** "Answer these questions to create your optimal study plan"
- **Style:** Large, bold text with gradient theme
- **Interactive:** No

#### 2. **Progress Indicator**
- **Text:** "Question X/20"
- **Percentage:** "(X%)"
- **Progress Bar:**
  - Visual: Linear progress bar with rounded corners
  - Color: Primary theme color
  - Animation: Smooth transition between questions
- **Updates:** Real-time as user progresses
- **Interactive:** No

#### 3. **Question Card** (Glassmorphic)
- **Style:** Glassmorphism with blur effect
- **Animation:**
  - Fade in (600ms)
  - Slide from right (easeOutCubic)
- **Content:**
  - **Question Text:** Large, bold heading
  - **Hint Text:** (if available) Smaller, gray subtext
  - **Answer Widget:** Changes based on question type
- **Interactive:** Contains interactive answer elements

#### 4. **Question Types & Answer Widgets**

##### A. **Multiple Select** (`QuestionType.multiSelect`)
**Example:** "What subjects are you studying?"

- **Display:** Grid of `FilterChip` widgets
- **Chips:**
  - **Unselected State:**
    - Background: Transparent with white border
    - Text: White
  - **Selected State:**
    - Background: Primary color (30% opacity)
    - Border: Primary color (solid)
    - Checkmark icon
- **Behavior:**
  - Tap to select/deselect
  - Multiple selections allowed
  - Stored as `List<String>`
- **Validation:** At least one selection required
- **Interactive:** Yes, each chip clickable

##### B. **Single Select** (`QuestionType.singleSelect`)
**Example:** "What's your current education level?"

- **Display:** Vertical list of option cards
- **Cards:**
  - **Unselected State:**
    - Background: Transparent (10% white)
    - Border: White (30% opacity)
    - Radio button icon (unchecked)
  - **Selected State:**
    - Background: Primary color (20% opacity)
    - Border: Primary color (solid)
    - Radio button icon (checked)
    - Bold text
- **Behavior:**
  - Tap to select (only one at a time)
  - Stored as `String`
- **Validation:** One selection required
- **Interactive:** Yes, each card clickable

##### C. **Slider** (`QuestionType.slider`)
**Example:** "How many minutes per day can you study?"

- **Display:** 
  - **Large Number:** Current value (e.g., "45 minutes")
  - **Slider Bar:** Draggable slider
  - **Min/Max Labels:** Below slider (e.g., "15 min" - "180 min")
- **Slider Properties:**
  - Min value: Defined per question
  - Max value: Defined per question
  - Divisions: Steps of 5 minutes
  - Color: Primary theme color
- **Behavior:**
  - Drag to adjust
  - Shows tooltip with value while dragging
  - Stored as `double`
- **Validation:** Any value within range
- **Interactive:** Yes, draggable

##### D. **Text Input** (`QuestionType.text`)
**Example:** "What are your learning goals?"

- **Display:** Multi-line text field
- **Text Field:**
  - Max lines: 3
  - Border: Rounded (16px) with glassmorphic style
  - Background: Transparent (10% white)
  - Hint: Question-specific placeholder
- **Behavior:**
  - Keyboard appears on tap
  - Stored as `String`
- **Validation:** Non-empty text required
- **Interactive:** Yes, text input

#### 5. **Error Message**
- **Display:** Red text below answer widget
- **Visibility:** Only when validation fails
- **Text:** "Please select at least one option" (or question-specific error)
- **Interactive:** No

#### 6. **Navigation Buttons**

##### Back Button:
- **Text:** "Back"
- **Style:** Outlined button with primary color border
- **Visibility:** Hidden on first question
- **Action:**
  - Calls `controller.previousQuestion()`
  - Animates to previous question
  - Restores previous answer
- **Interactive:** Yes, clickable

##### Next/Create Profile Button:
- **Text:** 
  - "Next" (questions 1-19)
  - "Create Profile" (question 20)
- **Style:** Filled button with primary color
- **Enabled:** Only when current question has valid answer
- **Disabled State:** 
  - 30% opacity
  - No interaction
- **Action:**
  - **Questions 1-19:**
    - Calls `controller.nextQuestion()`
    - Animates to next question
  - **Question 20:**
    - Calls `controller.submitOnboarding(userId)`
    - Shows loading screen
    - Saves all answers to Firebase
    - Marks onboarding as completed
    - **Success:** Navigates to Dashboard (removes all previous routes)
    - **Error:** Shows error message
- **Interactive:** Yes, clickable (when enabled)

#### 7. **Loading Screen**
**Shown during submission:**

```
┌─────────────────────────────────┐
│                                  │
│     [Spinning Indicator]         │
│                                  │
│  Creating Your Learning Profile  │
│                                  │
│  AI is analyzing your            │
│  responses...                    │
│                                  │
└─────────────────────────────────┘
```

- **Circular Progress Indicator:** Animated spinner
- **Title:** "Creating Your Learning Profile"
- **Subtitle:** "AI is analyzing your responses..."
- **Glassmorphic Card:** Beautiful blur effect
- **Duration:** Until Firebase save completes (typically 2-3 seconds)

### 20 Onboarding Questions

1. **Subject Selection** (Multi-select)
2. **Education Level** (Single-select)
3. **Daily Study Time** (Slider: 15-180 minutes)
4. **Learning Goals** (Text)
5. **Preferred Study Time** (Single-select: Morning/Afternoon/Evening/Night)
6. **Learning Style** (Single-select: Visual/Auditory/Kinesthetic/Reading)
7. **Exam Dates** (Text)
8. **Weak Topics** (Multi-select)
9. **Strong Topics** (Multi-select)
10. **Study Frequency** (Single-select: Daily/Every other day/Weekly)
11. **Difficulty Preference** (Single-select: Easy/Medium/Hard)
12. **Session Length** (Slider: 15-120 minutes)
13. **Reminder Preference** (Single-select: Yes/No)
14. **Social Learning** (Single-select: Yes/No)
15. **Competitive Mode** (Single-select: Yes/No)
16. **Audio Learning** (Single-select: Yes/No)
17. **Flashcard Preference** (Single-select: Images/Text/Both)
18. **Review Frequency** (Single-select: Daily/Weekly/Custom)
19. **Motivation Type** (Single-select: Points/Badges/Leaderboard/All)
20. **Additional Notes** (Text)

**Data Saved to Firebase:**
- All 20 answers stored in `users/{userId}/onboarding_data`
- `onboardingCompleted: true` flag set
- AI analyzes responses to:
  - Create personalized study schedule
  - Set appropriate difficulty levels
  - Recommend subjects and topics
  - Configure dashboard widgets

---

## 🧭 Main Navigation Structure

### GLASSMORPHIC BOTTOM NAVIGATION (`glassmorphic_bottom_nav.dart`)

**Location:** Bottom of EVERY screen in the app

**Visual Style:** Beautiful glassmorphic floating bar

```
┌─────────────────────────────────────────────┐
│                                             │
│  Screen Content                             │
│  (Scrollable)                               │
│                                             │
│                                             │
└─────────────────────────────────────────────┘
         
         ┌────────────────────────┐
         │  🏠  📚  🎙️  🤖  📝  📖 │  ← Floating Nav Bar
         │ Home Study Pod Tutor Tests Review│
         └────────────────────────┘
```

**Complete Button Breakdown:**

#### Button 1: **Home** 🏠
- **Icon:** home_rounded
- **Label:** "Home"
- **Gradient:** Purple to violet [#667eea → #764ba2]
- **Route:** `AppRouter.dashboardRoute`
- **Destination:** Dashboard Screen
- **Active State:** Glowing gradient background, white icon
- **Inactive State:** Transparent background, 60% white icon
- **Size:** 60x60px circle
- **Position:** Far left

#### Button 2: **Study** 📚
- **Icon:** book_rounded
- **Label:** "Study"
- **Gradient:** Pink to red [#f093fb → #F5576c]
- **Route:** `AppRouter.studyRoute`
- **Destination:** Study Screen
- **Active State:** Glowing gradient background, white icon
- **Inactive State:** Transparent background, 60% white icon
- **Size:** 60x60px circle
- **Position:** Second from left

#### Button 3: **Podcast** 🎙️ (CENTER - LARGER)
- **Icon:** mic_rounded
- **Label:** "Podcast"
- **Gradient:** Pink to purple [#E91E63 → #9C27B0]
- **Route:** `AppRouter.podcastGeneratorRoute`
- **Destination:** Podcast Generator Screen
- **Active State:** Glowing gradient background, white icon
- **Inactive State:** Transparent background, 60% white icon
- **Size:** 70x70px circle (LARGER than others)
- **Position:** Center (emphasized)
- **Special:** Center of attention design

#### Button 4: **AI Tutor** 🤖
- **Icon:** psychology_rounded
- **Label:** "AI Tutor"
- **Gradient:** Light blue to cyan [#4facfe → #00f2fe]
- **Route:** `AppRouter.aiTutorMainRoute`
- **Destination:** AI Tutor Main Screen
- **Active State:** Glowing gradient background, white icon
- **Inactive State:** Transparent background, 60% white icon
- **Size:** 60x60px circle
- **Position:** Second from right

#### Button 5: **Exams** 📝
- **Icon:** quiz_rounded
- **Label:** "Exams"
- **Gradient:** Green to cyan [#43e97b → #38f9d7]
- **Route:** `AppRouter.examsRoute`
- **Destination:** Exams Screen
- **Active State:** Glowing gradient background, white icon
- **Inactive State:** Transparent background, 60% white icon
- **Size:** 60x60px circle
- **Position:** Third from right

#### Button 6: **Review** 📖
- **Icon:** auto_stories_rounded
- **Label:** "Review"
- **Gradient:** Pink to yellow [#fa709a → #fee140]
- **Route:** `AppRouter.reviewRoute`
- **Destination:** Retention Review Screen
- **Active State:** Glowing gradient background, white icon
- **Inactive State:** Transparent background, 60% white icon
- **Size:** 60x60px circle
- **Position:** Far right

**Interaction Behavior:**
- **Tap Animation:** Scale effect (300ms ease-in-out)
- **Active Button:** Glows with gradient + shadow
- **Navigation:** `pushReplacementNamed()` - replaces current screen
- **Sound:** Subtle tap sound (if sound enabled)
- **Haptic:** Light haptic feedback on tap

**Visual Effects:**
- **Glassmorphism:** 10px blur backdrop filter
- **Gradient Background:** White 20% to 10% opacity
- **Border:** 1.5px white border (30% opacity)
- **Shadow:** Black shadow (10% opacity, 20px blur, 10px offset)
- **Border Radius:** 30px (perfectly rounded)
- **Margin:** 16px from screen edges
- **Height:** 75px

**Accessibility:**
- **Semantic Labels:** Each button has proper label
- **Touch Target:** Minimum 48x48px (exceeds requirement)
- **High Contrast:** Visible in light and dark themes
- **Screen Reader:** Announces button labels

---

### FLOATING JOURNAL BUTTON (`floating_journal_button.dart`)

**Location:** Bottom right corner of most screens (above nav bar)

```
                                  ┌────┐
                                  │ ✍️  │  ← Floating
                                  └────┘     Journal
         ┌────────────────────────┐
         │  🏠  📚  🎙️  🤖  📝  📖 │  ← Nav Bar
         └────────────────────────┘
```

**UI Elements:**
- **Shape:** Circular button (56x56px)
- **Icon:** ✍️ (edit icon)
- **Background:** Gradient (orange to pink)
- **Position:** Bottom right, 80px from bottom, 16px from right
- **Shadow:** Glowing shadow effect
- **Animation:** Pulse effect when idle

**Action:**
- **Tap:** Opens Journal Entry Dialog
- **Quick Note:** Can add journal entry from any screen
- **Backend:** Saves to `JournalService`
- **No Navigation:** Modal overlay, stays on current screen

---

## 📊 Dashboard Screen

### DASHBOARD SCREEN (`dashboard_screen.dart`)

**Location in User Journey:** Default home screen after login/onboarding

**Purpose:** Central hub showing personalized learning data, AI insights, and quick actions

**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│ [☰]  DASHBOARD          [⚔️][👥][👫][⚙️]│  ← App Bar
├─────────────────────────────────────────┤
│                                         │
│ [Pull to Refresh]                       │
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ 🧪 TESTING MODE                     ││  ← Testing Banner
│ │ No payments • Free premium access   ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │   GAMIFICATION DASHBOARD            ││  ← Widget 1
│ │                                     ││
│ │   Level 12  ⭐ 1,250 XP            ││
│ │   ████████░░ 85% to Level 13       ││
│ │                                     ││
│ │   🎯 Daily Streak: 7 days          ││
│ │   🏆 Total Achievements: 23        ││
│ │   👑 Rank: #45 in Mathematics      ││
│ └─────────────────────────────────────┘│
│                                         │
│ ⚠️ [XP DECAY WARNING]                  │  ← Widget 2
│ ┌─────────────────────────────────────┐│
│ │ ⏰ Physics XP Decaying!             ││
│ │ -50 XP in 2 days if not reviewed   ││
│ │ [Take Action →]                     ││
│ └─────────────────────────────────────┘│
│                                         │
│ 🎯 [WEAK SPOT ALERTS]                  │  ← Widget 3
│ ┌─────────────────────────────────────┐│
│ │ ⚠️ Calculus - Integration           ││
│ │ Mastery: 45% (Needs Review)         ││
│ │ Last reviewed: 14 days ago          ││
│ │ [Review Now →]                      ││
│ └─────────────────────────────────────┘│
│                                         │
│ 📊 [MASTERY VISUALIZATION]             │  ← Widget 4
│ ┌─────────────────────────────────────┐│
│ │   Subject Mastery Overview          ││
│ │                                     ││
│ │   Mathematics    ████████░ 85%     ││
│ │   Physics        ██████░░░ 65%     ││
│ │   Chemistry      ███████░░ 75%     ││
│ │   Biology        ████████░ 82%     ││
│ │                                     ││
│ │   [View Detailed Analytics →]       ││
│ └─────────────────────────────────────┘│
│                                         │
│ ⚔️ [BATTLE SUGGESTIONS]                │  ← Widget 5
│ ┌─────────────────────────────────────┐│
│ │ 🎮 Ready for a Challenge?           ││
│ │                                     ││
│ │ Suggested Opponent: Alex_92         ││
│ │ Subject: Mathematics                ││
│ │ Skill Match: 95%                    ││
│ │                                     ││
│ │ [Challenge Now →]                   ││
│ └─────────────────────────────────────┘│
│                                         │
│ 📚 [SUBJECT XP CARDS]                  │  ← Widget 6
│ ┌──────────┐ ┌──────────┐             │
│ │ 📐 Math  │ │ ⚗️ Chem  │             │
│ │ +250 XP  │ │ +180 XP  │             │
│ │ Level 15 │ │ Level 12 │             │
│ │ [Study→] │ │ [Study→] │             │
│ └──────────┘ └──────────┘             │
│                                         │
│ 👥 [FRIEND ACTIVITY FEED]              │  ← Widget 7
│ ┌─────────────────────────────────────┐│
│ │ 🏆 Sarah completed Calculus Exam    ││
│ │ ⚡ Mike earned "Quiz Master" badge  ││
│ │ 📚 Emma studied for 2 hours today   ││
│ │ [See All Activity →]                ││
│ └─────────────────────────────────────┘│
│                                         │
│ 💰 [MARKETPLACE EARNINGS]              │  ← Widget 8
│ ┌─────────────────────────────────────┐│
│ │ 💵 Your Notes Earnings              ││
│ │                                     ││
│ │ Total Earned: $125.50               ││
│ │ This Month: $23.00                  ││
│ │ Downloads: 47                       ││
│ │                                     ││
│ │ [View Earnings] [Publish New Note]  ││
│ └─────────────────────────────────────┘│
│                                         │
│ [Bottom padding for nav bar]            │
│                                         │
└─────────────────────────────────────────┘
         ┌────────────────────────┐
         │  🏠  📚  🎙️  🤖  📝  📖 │  ← Bottom Nav
         └────────────────────────┘
               ✍️  ← Floating Journal
```

### Every Dashboard Component Explained

#### **App Bar** (SliverAppBar)

**Left Side:**
- **☰ Menu Button:**
  - Opens drawer menu
  - Shows: Profile, All Features, Settings, Logout
  - Action: `Scaffold.of(context).openDrawer()`

**Center:**
- **"Dashboard" Title:**
  - Gradient text effect
  - Animates with scroll
  - Expands to 120px when at top

**Right Side (4 Buttons):**

1. **⚔️ Battle Arena Button:**
   - Icon: sports_esports
   - Tooltip: "Battle Arena"
   - Action: `AppRouter.pushNamed(context, AppRouter.battleRoute)`
   - Destination: Battle Main Screen

2. **👥 Friends Button:**
   - Icon: people_outline
   - Tooltip: "Friends"
   - Action: `AppRouter.pushNamed(context, '/social/friends')`
   - Destination: Friends Screen

3. **👫 Groups Button:**
   - Icon: groups_outlined
   - Tooltip: "Groups"
   - Action: `AppRouter.pushNamed(context, '/social/groups')`
   - Destination: Groups Screen

4. **⚙️ Settings Button:**
   - Icon: settings_outlined
   - Action: `AppRouter.pushNamed(context, AppRouter.settingsRoute)`
   - Destination: Settings Screen

#### **Pull to Refresh**
- **Gesture:** Pull down from top
- **Action:** Calls `_loadDashboardData()`
- **Reloads:** All dashboard widgets
- **Animation:** Circular progress indicator
- **Backend:** Fetches fresh data from `Dashboard2Service`

#### **Widget 1: Testing Mode Banner**
- **Visibility:** Only when `PaymentConfig.isPaymentsEnabled = false`
- **Color:** Orange gradient
- **Icon:** 🧪 (science_outlined)
- **Title:** "🧪 TESTING MODE"
- **Subtitle:** "No payments required • Free premium access for testing"
- **Purpose:** Indicates app is in test mode (no payments)
- **Interactive:** No (informational only)

#### **Widget 2: Gamification Dashboard** (`GamificationDashboard`)

**Content:**
- **Level Display:**
  - Shows current level (e.g., "Level 12")
  - Total XP (e.g., "⭐ 1,250 XP")
  - Progress bar to next level
  - Percentage (e.g., "85% to Level 13")

- **Daily Streak:**
  - 🎯 Icon
  - Streak count (e.g., "7 days")
  - Background glow if streak >7 days

- **Total Achievements:**
  - 🏆 Icon
  - Count (e.g., "23 achievements unlocked")
  - **Tap Action:** Navigates to Achievements Screen

- **Leaderboard Rank:**
  - 👑 Icon
  - Subject-specific rank (e.g., "#45 in Mathematics")
  - **Tap Action:** Opens leaderboard

**Interactive Elements:**
- **Tap Overall Card:** Opens full Gamification Screen
- **Tap Progress Bar:** Shows XP breakdown
- **Tap Achievements:** Navigates to Achievements Screen

**Data Source:** `_dashboardData['gamification']`

#### **Widget 3: XP Decay Warnings** (`XPDecayWarningWidget`)

**Shown When:** Subject XP at risk of decaying

**Card Content:**
- **Icon:** ⏰ (warning icon) - Color varies by urgency
- **Urgency Levels:**
  - 🔴 Critical: Red (1-2 days left)
  - 🟡 High: Orange (3-5 days)
  - 🟢 Medium: Yellow (6-7 days)

- **Subject Name:** e.g., "Physics XP Decaying!"
- **Decay Amount:** e.g., "-50 XP"
- **Days Until Decay:** e.g., "in 2 days"
- **Reason:** e.g., "Not reviewed in 14 days"
- **Recommendation:** AI-generated suggestion

- **Take Action Button:**
  - Text: "Take Action →"
  - Style: Primary color
  - Action: 
    - Tracks analytics event
    - Navigates to `/study/{subject}`
    - Opens study session for that subject

**Multiple Warnings:**
- Shows up to 3 most urgent
- Sorted by urgency (critical first)
- Each in separate card

**Data Source:** `_dashboardData['xpDecayWarnings']`

#### **Widget 4: Weak Spot Alerts** (`WeakSpotAlertWidget`)

**Shown When:** Topic mastery below threshold

**Card Content:**
- **Icon:** ⚠️ (alert icon)
- **Subject & Topic:** e.g., "Calculus - Integration"
- **Mastery Level:** Progress bar + percentage (e.g., "45%")
- **Status:** 
  - 🔴 Critical: <40% mastery
  - 🟡 Warning: 40-60% mastery
  - 🟢 Attention: 60-75% mastery

- **Days Since Review:** e.g., "Last reviewed: 14 days ago"
- **Has Decayed Flag:** Shows if mastery has dropped
- **Recommendation:** AI suggestion (e.g., "Practice 10 questions")

- **Review Now Button:**
  - Text: "Review Now →"
  - Style: Urgent color based on status
  - Action:
    - Tracks analytics event
    - Navigates to flashcard session for this topic
    - Opens targeted practice

**Multiple Alerts:**
- Shows top 3 weak spots
- Sorted by urgency
- Each in separate card

**Data Source:** `_dashboardData['weakSpotAlerts']`

#### **Widget 5: Mastery Visualization** (`MasteryVisualizationWidget`)

**Card Content:**
- **Title:** "Subject Mastery Overview"
- **Subject List:** All subjects user is studying

**Each Subject Row:**
- **Icon:** Subject-specific emoji
  - 📐 Mathematics
  - ⚗️ Chemistry
  - 🧬 Biology
  - ⚛️ Physics
  - 📚 Other subjects

- **Subject Name:** Left-aligned text
- **Progress Bar:** 
  - Horizontal bar showing mastery
  - Color-coded:
    - 🟢 Green: 80-100% (excellent)
    - 🔵 Blue: 60-79% (good)
    - 🟡 Yellow: 40-59% (needs improvement)
    - 🔴 Red: 0-39% (critical)
  - Animated fill
  - Percentage text at end

- **Interactive:** Tap row to view detailed analytics

**Bottom Button:**
- **"View Detailed Analytics →":**
  - Opens AI Analytics Dashboard
  - Shows comprehensive breakdown
  - Topic-level mastery
  - Time spent per topic
  - Predicted exam scores

**Data Source:** `_dashboardData['masteryVisualization']`

#### **Widget 6: Battle Suggestions** (`BattleSuggestionWidget`)

**Shown When:** AI finds suitable opponent

**Card Content:**
- **Title:** "🎮 Ready for a Challenge?"
- **Opponent Profile:**
  - **Name:** e.g., "Alex_92"
  - **Avatar:** Profile image
  - **Level:** e.g., "Level 14"
  - **Win Rate:** e.g., "73%"

- **Match Details:**
  - **Subject:** e.g., "Mathematics"
  - **Difficulty:** Easy/Medium/Hard
  - **Skill Match:** e.g., "95%" (how evenly matched)
  - **Estimated Duration:** e.g., "10 minutes"

- **Why Suggested:** AI reasoning
  - "Similar skill level"
  - "Both improving in this subject"
  - "Online now"

- **Challenge Now Button:**
  - Text: "Challenge Now →"
  - Style: Gradient (game-themed)
  - Action:
    - Tracks analytics event
    - Creates battle invitation
    - Navigates to Battle Waiting Room
    - Sends push notification to opponent

**Alternative Suggestions:**
- Shows 1-3 suggested opponents
- Swipeable carousel
- **Pass Button:** Shows next suggestion

**No Suggestions State:**
- Shows "No opponents available"
- **Find Battle Button:** Opens Battle Discovery

**Data Source:** `_dashboardData['battleSuggestions']`

#### **Widget 7: Subject XP Cards** (`SubjectXPWidget`)

**Display:** Horizontal scrollable row of cards

**Each Card:**
- **Subject Icon:** Large emoji (📐 ⚗️ 🧬 ⚛️)
- **Subject Name:** e.g., "Mathematics"
- **XP Gained Today:** e.g., "+250 XP" (green text)
- **Current Level:** e.g., "Level 15"
- **Progress to Next Level:**
  - Small progress bar
  - XP needed (e.g., "350/500 XP")

- **Study Button:**
  - Text: "Study →"
  - Style: Compact button
  - Action: 
    - Navigates to Study Screen
    - Pre-selects this subject
    - Starts flashcard session

**Card Interaction:**
- **Tap Card:** Opens subject detail view
- **Long Press:** Shows quick actions menu
  - Start Study Session
  - View Analytics
  - Take Practice Exam
  - Review Weak Spots

**Visual:**
- **Glassmorphic cards**
- **Gradient accents** (subject-specific colors)
- **3D effect** on hover/tap
- **Animated XP counter**

**Scrolling:**
- Horizontal scroll
- Snap to card
- Shows 1.5 cards at a time (hint more content)

**Data Source:** `_dashboardData['subjectXPCards']`

#### **Widget 8: Friend Activity Feed** (`FriendActivityFeedWidget`)

**Card Content:**
- **Title:** "👥 What Your Friends Are Doing"

**Activity Items (List):**
Each item shows:
- **Friend Avatar:** Small circular image
- **Friend Name:** e.g., "Sarah"
- **Action Icon:**
  - 🏆 Completed exam
  - ⚡ Earned badge
  - 📚 Study session
  - ⚔️ Won battle
  - 🎯 Streak milestone
  - ⭐ Level up

- **Activity Text:**
  - e.g., "completed Calculus Exam"
  - e.g., "earned 'Quiz Master' badge"
  - e.g., "studied for 2 hours today"
  - e.g., "reached a 30-day streak!"

- **Time Stamp:** e.g., "2 hours ago"

**Interactive Elements:**
- **Tap Activity:** Views friend's profile or achievement
- **Like Button:** Heart icon to react
- **Comment Button:** Add encouraging message
- **Challenge Button:** Send battle invite (if applicable)

**See All Button:**
- Text: "See All Activity →"
- Action: Opens full Social Feed Screen
- Shows complete activity timeline

**No Activity State:**
- Shows "No recent activity"
- **Add Friends Button:** Opens Friends Screen

**Data Source:** `_dashboardData['friendActivity']`

#### **Widget 9: Marketplace Earnings** (`_buildMarketplaceEarnings()`)

**Shown When:** User has published notes in marketplace

**Card Content:**
- **Title:** "💰 Your Notes Earnings"
- **Icon:** 💵 Money icon

**Earnings Display:**
- **Total Earned:**
  - Large number: e.g., "$125.50"
  - All-time earnings
  - Currency formatting

- **This Month:**
  - Smaller number: e.g., "$23.00"
  - Current month earnings
  - Percentage change from last month

- **Statistics:**
  - **Downloads:** e.g., "47 downloads"
  - **Average Rating:** e.g., "4.8 ⭐"
  - **Active Notes:** e.g., "12 published"

- **Top Earning Note:**
  - Note title
  - Price
  - Downloads
  - Revenue

**Action Buttons:**

1. **View Earnings Button:**
   - Text: "View Earnings"
   - Style: Outlined
   - Action: `Navigator.push(context, MaterialPageRoute(builder: (_) => MyEarningsScreen()))`
   - Destination: My Earnings Screen
   - Shows: Detailed earnings breakdown, transaction history

2. **Publish New Note Button:**
   - Text: "Publish New Note"
   - Style: Filled (primary color)
   - Action: `Navigator.push(context, MaterialPageRoute(builder: (_) => PublishNoteScreen()))`
   - Destination: Publish Note Screen
   - Opens: Note upload and publishing flow

**No Earnings State:**
- Shows "Start earning by publishing your notes!"
- **Get Started Button:** Opens Publishing Guide

**Data Source:** `MarketplaceService().getUserEarnings(userId)`

---

### Dashboard Loading States

#### **Initial Load:**
```
┌─────────────────────────────────┐
│                                 │
│     [Spinning Indicator]        │
│                                 │
│   Loading your dashboard...     │
│                                 │
└─────────────────────────────────┘
```

#### **Error State:**
```
┌─────────────────────────────────┐
│         [❌ Error Icon]          │
│   Error loading dashboard       │
│   [Error message details]       │
│      [Retry Button]             │
└─────────────────────────────────┘
```

#### **Empty State (New User):**
```
┌─────────────────────────────────┐
│      [🎓 Welcome Icon]          │
│   Welcome to Flaire!            │
│   Start by uploading study      │
│   materials or creating         │
│   your first flashcard set      │
│                                 │
│   [Get Started Button]          │
└─────────────────────────────────┘
```

---

### Dashboard Analytics & Backend

**Data Flow:**
1. Dashboard loads → Calls `Dashboard2Service().getDashboardData(userId)`
2. Service fetches:
   - User profile data
   - XP and levels from `GamificationService`
   - Mastery data from `MasteryTrackingService`
   - Friend activity from `SocialService`
   - Battle suggestions from `BattleMatchmakingService`
   - Earnings from `MarketplaceService`
3. Data processed and cached
4. Widgets render with data
5. Real-time updates via Firestore listeners

**Performance Tracking:**
- Load time logged to Analytics
- Widget render count tracked
- Session duration measured
- User interactions tracked

**Refresh Behavior:**
- Pull-to-refresh: Full data reload
- Auto-refresh: Every 5 minutes (background)
- Real-time: Firestore listeners for critical data (XP, battles)

---

## 📚 Study Module

### STUDY SCREEN (`study_screen.dart`)

**Location in User Journey:** Bottom Nav → Study Button (📚)

**Purpose:** Create and manage AI-generated flashcard study sessions

**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│  STUDY                        [🔄]      │  ← App Bar
├─────────────────────────────────────────┤
│ [Pull to Refresh]                       │
│                                         │
│ ┌─────────────────────────────────────┐│
│ │   QUICK START                       ││  ← Section 1
│ │                                     ││
│ │   Start a study session with       ││
│ │   AI-generated flashcards          ││
│ │   tailored to your learning style  ││
│ │                                     ││
│ │   [🎓 Start Study Session]         ││
│ │                                     ││
│ └─────────────────────────────────────┘│
│                                         │
│ STUDY SUBJECTS                          │  ← Section 2
│ ┌───────────┐  ┌───────────┐          │
│ │ 📐 Math   │  │ ⚗️ Chem   │          │
│ │ 12 Topics │  │ 8 Topics  │          │
│ │ Level 15  │  │ Level 12  │          │
│ │ 85% Mast. │  │ 73% Mast. │          │
│ └───────────┘  └───────────┘          │
│ ┌───────────┐  ┌───────────┐          │
│ │ 🧬 Bio    │  │ ⚛️ Physics│          │
│ │ 15 Topics │  │ 10 Topics │          │
│ │ Level 10  │  │ Level 14  │          │
│ │ 68% Mast. │  │ 79% Mast. │          │
│ └───────────┘  └───────────┘          │
│                                         │
│ RECENT SESSIONS                         │  ← Section 3
│ ┌─────────────────────────────────────┐│
│ │ 📚 Calculus - Integration           ││
│ │ Completed 2 hours ago               ││
│ │ 25/30 cards • 83% accuracy          ││
│ │ +150 XP earned                      ││
│ └─────────────────────────────────────┘│
│ ┌─────────────────────────────────────┐│
│ │ ⚗️ Chemistry - Organic Compounds    ││
│ │ Completed yesterday                 ││
│ │ 40/40 cards • 92% accuracy          ││
│ │ +200 XP earned                      ││
│ └─────────────────────────────────────┘│
│                                         │
│ [View All →]                            │
│                                         │
│ [Bottom padding]                        │
│                                         │
└─────────────────────────────────────────┘
         ┌────────────────────────┐
         │  🏠  📚  🎙️  🤖  📝  📖 │  ← Active: Study
         └────────────────────────┘
```

### Every Study Screen Element

#### **App Bar**

**Title:**
- **Text:** "Study"
- **Style:** Glassmorphic text with gradient theme
- **Font:** Large, bold (headline2)

**Actions:**
- **🔄 Refresh Button:**
  - Icon: refresh (white)
  - Action: Calls `_loadData()`
  - Reloads:
    - Recent sessions from `StudyProvider`
    - Courses from `DocumentProvider`
  - Shows loading indicator during refresh

#### **Section 1: Quick Start Card** (`_buildQuickStartSection()`)

**Glass Card Container:**
- **Glassmorphic design** with blur effect
- **Padding:** 24px all around

**Content:**

1. **"Quick Start" Title:**
   - Style: Bold headline2
   - Color: Primary text color

2. **Description Text:**
   - Text: "Start a study session with AI-generated flashcards tailored to your learning style."
   - Style: body1, secondary text color
   - Purpose: Explains the feature

3. **Start Study Session Button** (`LoadingButton`)
   - **Icon:** 🎓 (school icon)
   - **Text:** "Start Study Session"
   - **Style:** Primary color button, full width
   - **States:**
     - **Normal:** Enabled, blue gradient
     - **Loading:** Shows CircularProgressIndicator, disabled
     - **Disabled:** Gray, not clickable
   
   - **Action:** Calls `_showSubjectSelectionDialog()`
   
   - **Subject Selection Dialog:**
     ```
     ┌─────────────────────────────┐
     │ Select Study Subject        │
     ├─────────────────────────────┤
     │                             │
     │ [📐 Mathematics]            │
     │ 15 chapters                 │
     │                             │
     │ [⚗️ Chemistry]              │
     │ 12 chapters                 │
     │                             │
     │ [🧬 Biology]                │
     │ 18 chapters                 │
     │                             │
     │ [⚛️ Physics]                │
     │ 10 chapters                 │
     │                             │
     │          [Cancel]            │
     └─────────────────────────────┘
     ```
     
     **Dialog Elements:**
     - **Title:** "Select Study Subject"
     - **List of Subjects:** Each subject as ListTile
     - **Each ListTile:**
       - **Title:** Subject name
       - **Subtitle:** "X chapters"
       - **Tap Action:**
         - Closes dialog
         - Calls `_startStudySession(courseId, courseTitle)`
     - **Cancel Button:** Closes dialog

   - **Backend Flow (_startStudySession):**
     1. Calls `studyProvider.startStudySession(userId, subjectId, type: 'flashcards')`
     2. Creates new study session in Firebase
     3. **Success:**
        - Navigates to `AppRouter.flashcardSessionRoute`
        - Passes arguments:
          - `sessionId`: Generated ID
          - `subject`: Subject name
          - `topic`: "General Review"
     4. **Error:**
        - Shows SnackBar with error message
        - Red background
        - Error text from provider

**No Courses State:**
If user has no uploaded documents:
```
┌─────────────────────────────────┐
│    [📄 Upload Icon (64px)]      │
│                                 │
│    No Study Materials           │
│                                 │
│  Upload documents to create     │
│  personalized study sessions    │
│                                 │
│   [Upload Document Button]      │
└─────────────────────────────────┘
```

- **Upload Document Button:**
  - Action: `AppRouter.pushNamed(context, AppRouter.documentUploadRoute)`
  - Destination: Document Upload Screen

#### **Section 2: Study Subjects** (`_buildSubjectSelection()`)

**Section Header:**
- **"Study Subjects" Title:** Bold headline2

**Grid Layout:**
- **Type:** 2-column grid
- **Spacing:** 16px between cards
- **Aspect Ratio:** 1.2 (slightly wider than tall)
- **Scrolling:** Embedded in page scroll (not separate)

**Each Subject Card** (`SubjectSelectionCard`)

```
┌──────────────────────┐
│  📐                  │  ← Subject Icon (48px)
│  Mathematics         │  ← Subject Name
│                      │
│  12 Topics           │  ← Topic Count
│  Level 15            │  ← Current Level
│  █████████░ 85%      │  ← Mastery Progress Bar
│                      │
│  Last studied: 2h ago│  ← Last Activity
│                      │
└──────────────────────┘
```

**Card Elements:**

1. **Subject Icon:**
   - Large emoji/icon (48x48px)
   - Subject-specific:
     - 📐 Mathematics
     - ⚗️ Chemistry
     - 🧬 Biology
     - ⚛️ Physics
     - 💻 Computer Science
     - 🌍 Geography
     - 📚 Other subjects
   - Position: Top center

2. **Subject Name:**
   - Bold text
   - 18px font size
   - Below icon

3. **Topic Count:**
   - Text: "X Topics"
   - Secondary color
   - Small font (14px)

4. **Level Badge:**
   - Text: "Level X"
   - Badge style with background
   - Shows XP progression

5. **Mastery Progress Bar:**
   - Horizontal progress indicator
   - Color-coded:
     - 🟢 Green: 80-100%
     - 🔵 Blue: 60-79%
     - 🟡 Yellow: 40-59%
     - 🔴 Red: 0-39%
   - Percentage text at end
   - Animated on appearance

6. **Last Activity:**
   - Text: "Last studied: X ago"
   - Gray text
   - Relative time format:
     - "2m ago", "3h ago", "2d ago", "1w ago"

**Card Interaction:**
- **Tap:** Calls `_startStudySession(course.id, course.title)`
- **Long Press:** Shows quick actions menu:
  - Start Study Session
  - View Analytics
  - Edit Subject
  - Remove Subject
- **Haptic Feedback:** Light vibration on tap
- **Animation:** Scale + shadow effect on press

**Card Visual Effects:**
- **Glassmorphic background**
- **Gradient border** (subject color)
- **Shadow:** Subtle elevation
- **Hover Effect:** Slight scale increase (1.05x)

#### **Section 3: Recent Sessions** (`_buildRecentSessions()`)

**Visibility:** Only shown if user has past sessions

**Section Header:**
- **Title:** "Recent Sessions" (left)
- **View All Link:** (right)
  - Text: "View All"
  - Action: Navigates to Analytics Screen
  - Shows full history

**Session List:**
Shows 3 most recent sessions

**Each Session Card** (`StudySessionCard`)

```
┌─────────────────────────────────────┐
│ 📚 Calculus - Integration           │
│                                     │
│ Completed 2 hours ago               │
│ Duration: 25 minutes                │
│                                     │
│ ⚡ Performance:                     │
│ • 25/30 cards completed             │
│ • 83% accuracy                      │
│ • +150 XP earned                    │
│                                     │
│ Weak areas:                         │
│ • Chain Rule (2 errors)             │
│ • U-Substitution (1 error)          │
│                                     │
│ [Review Mistakes] [Continue →]      │
└─────────────────────────────────────┘
```

**Card Elements:**

1. **Header:**
   - **Icon:** Subject icon (📚)
   - **Title:** "Subject - Topic"
   - **Time:** Relative time ago

2. **Session Metadata:**
   - Completion time
   - Duration
   - Cards completed/total
   - Accuracy percentage
   - XP earned

3. **Performance Stats:**
   - Visual progress bar
   - Color-coded by accuracy
   - Icons for quick recognition

4. **Weak Areas:**
   - Lists topics with errors
   - Shows error count per topic
   - Highlights areas needing review

5. **Action Buttons:**
   - **Review Mistakes:**
     - Opens flashcard player with only failed cards
     - Targeted practice
   - **Continue →:**
     - Opens full analytics for this session
     - Detailed breakdown

**Card Interaction:**
- **Tap Card:** Opens Analytics Screen with session details
- **Swipe Left:** Delete session (with confirmation)
- **Swipe Right:** Bookmark/favorite session

**Empty State:**
If no recent sessions:
- Section is hidden (`.shrink()`)
- Shows nothing (clean UI)

---

### FLASHCARD SESSION SCREEN (`flashcard_session_screen.dart`)

**Location:** Started from Study Screen → Subject Selection

**Purpose:** Interactive flashcard study session with AI-powered learning

─┘           │
│                                         │
│              ↑                          │
│          Swipe Up                       │
│         (Show Hint)                     │
│                                         │
│   ←  Swipe Left        Swipe Right  →  │
│    (Don't Know)           (Know It)     │
│                                         │
│              ↓                          │
│          Swipe Down                     │
│        (Mark for Review)                │
│                                         │
├─────────────────────────────────────────┤
│                                         │
│ [🔉] [⏸️] [🔊] [♻️] [⭐]               │
│                                         │
└─────────────────────────────────────────┘
```

### Every Flashcard Session Element

#### **Top Bar:**

1. **← Exit Button:**
   - Action: Shows exit confirmation dialog
   - **Dialog:**
     ```
     ┌─────────────────────────┐
     │ Exit Study Session?     │
     │                         │
     │ Your progress will be   │
     │ saved                   │
     │                         │
     │ [Cancel]  [Exit]        │
     └─────────────────────────┘
     ```
   - **Exit:** Saves progress, navigates back
   - **Cancel:** Continues session

2. **Subject Title:**
   - Displays: "Mathematics - Integration"
   - Centered text

3. **⚙️ Settings Button:**
   - Opens session settings
   - Options:
     - Auto-play voice
     - Card shuffle
     - Time per card
     - Difficulty adjustment

4. **? Help Button:**
   - Shows gesture tutorial
   - Explains swipe actions

**Progress Bar:**
- Shows: "15/30 (50%)"
- Visual progress bar below
- Color changes as user progresses:
  - 🔴 Red: 0-25%
  - 🟡 Yellow: 25-50%
  - 🔵 Blue: 50-75%
  - 🟢 Green: 75-100%

#### **Flashcard Container:**

**Front Side (Question):**
```
┌──────────────────────────┐
│                          │
│   📚 Mathematics         │
│                          │
│   QUESTION               │
│                          │
│   What is the derivative │
│   of x² + 3x?           │
│                          │
│                          │
│   [👆 Tap to flip]       │
│                          │
└──────────────────────────┘
```

**Card Properties:**
- **3D Effect:** Glassmorphic with shadow
- **Size:** Responsive (fits screen)
- **Padding:** 32px
- **Border Radius:** 24px
- **Background:** Gradient based on subject

**Back Side (Answer):**
```
┌──────────────────────────┐
│                          │
│   ANSWER                 │
│                          │
│   2x + 3                 │
│                          │
│   Explanation:           │**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│ [← Exit]  Mathematics   [⚙️] [?]        │
│ ──────────────────────────────────      │
│ Progress: 15/30 (50%)                   │
├─────────────────────────────────────────┤
│                                         │
│                                         │
│      ┌─────────────────────┐           │
│      │                     │           │
│      │   FLASHCARD         │           │
│      │                     │           │
│      │   What is the       │           │
│      │   derivative of     │           │
│      │   x² + 3x?          │           │
│      │                     │           │
│      │                     │           │
│      │   [Tap to Flip]     │           │
│      │                     │           │
│      └────────────────────
│   Using the power rule:  │
│   d/dx(x²) = 2x         │
│   d/dx(3x) = 3          │
│   Therefore: 2x + 3      │
│                          │
│   [👆 Tap to flip]       │
│                          │
└──────────────────────────┘
```

**Flip Animation:**
- **Tap Anywhere:** Flips card (3D rotation)
- **Duration:** 400ms
- **Curve:** easeInOut
- **Axis:** Horizontal rotation (Y-axis)

#### **Gesture Controls:**

**1. Swipe Right → (Know It) ✅**
- **Threshold:** 100px swipe
- **Color:** Green overlay fades in
- **Haptic:** Success vibration
- **Action:**
  - Marks card as "known"
  - Increases mastery for topic
  - +10 XP
  - Shows next card
- **Backend:** Updates Firestore mastery level

**2. Swipe Left ← (Don't Know) ❌**
- **Threshold:** 100px swipe
- **Color:** Red overlay fades in
- **Haptic:** Error vibration
- **Action:**
  - Marks card as "needs review"
  - Card appears again later in session
  - No XP penalty
  - Shows next card
- **Backend:** Marks for spaced repetition

**3. Swipe Up ↑ (Show Hint) 💡**
- **Threshold:** 80px swipe
- **Overlay:** Blue hint bubble appears
- **Content:**
  - AI-generated hint
  - Doesn't reveal full answer
  - Example: "Think about the power rule"
- **Action:**
  - Shows hint overlay
  - Card remains active
  - Can still swipe left/right after hint

**4. Swipe Down ↓ (Mark for Review) ⭐**
- **Threshold:** 80px swipe
- **Color:** Yellow bookmark icon
- **Action:**
  - Bookmarks card for later review
  - Adds to "Favorites" collection
  - Continues to next card
  - User can create custom study set from bookmarks

#### **Bottom Control Bar:**

1. **🔉 Volume Down:**
   - Decreases TTS volume
   - Range: 0-100%
   - Visual feedback: Volume slider

2. **⏸️ Pause/Play:**
   - Pauses session timer
   - Auto-advance stops
   - Shows resume overlay

3. **🔊 Volume Up:**
   - Increases TTS volume
   - Range: 0-100%
   - Visual feedback: Volume slider

4. **♻️ Shuffle:**
   - Randomizes remaining cards
   - Haptic feedback
   - Toast: "Cards shuffled"

5. **⭐ Favorites:**
   - Shows bookmarked cards count
   - Badge shows number
   - Tap: Opens favorites quick view

#### **Text-to-Speech (TTS):**

**Auto-Read Feature:**
- Reads question when card appears
- Reads answer when flipped
- Natural voice (Google/Apple TTS)
- Language: Matches card language
- Speed: Adjustable in settings

**Manual Controls:**
- **Speaker Icon (on card):** Replay audio
- **Hold to Stop:** Long press stops reading

#### **Session Completion:**

When all cards reviewed:

```
┌─────────────────────────────────┐
│                                 │
│     🎉 Session Complete!        │
│                                 │
│     ⭐ +450 XP Earned            │
│                                 │
│     📊 Your Performance:        │
│     • 25/30 Correct (83%)       │
│     • 5 Need Review             │
│     • 10 minutes studied        │
│                                 │
│     🧠 Mastery Update:          │
│     Integration: 78% → 85%      │
│                                 │
│  [Review Mistakes]  [Finish]    │
│                                 │
└─────────────────────────────────┘
```

**Completion Dialog Elements:**

1. **🎉 Celebration Animation:**
   - Confetti particles
   - Fireworks effect
   - Sound effect (if enabled)

2. **XP Earned Display:**
   - Large number with animation
   - Counts up from 0
   - Golden glow effect

3. **Performance Stats:**
   - Correct/Total cards
   - Accuracy percentage
   - Time spent
   - Cards per minute

4. **Mastery Update:**
   - Before/after percentages
   - Progress animation
   - Subject-specific

5. **Action Buttons:**
   - **Review Mistakes:**
     - Opens new session with only incorrect cards
     - Immediate practice
   - **Finish:**
     - Saves session
     - Returns to Study Screen
     - Updates dashboard

**Backend Save:**
- Session data saved to Firestore
- Updates user mastery levels
- Adds XP to profile
- Triggers achievement checks
- Updates analytics dashboard

---

## 🎙️ AI Podcast Generator

### PODCAST GENERATOR SCREEN (`podcast_generator_screen.dart`)

**Location:** Bottom Nav → Podcast Button (🎙️) - CENTER BUTTON

**Purpose:** Convert study materials into AI-generated podcast episodes

**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│  🎙️ AI Podcast Generator    [📚Library]│
├─────────────────────────────────────────┤
│ [Pull to Refresh]                       │
│                                         │
│  Transform your notes into engaging     │
│  podcast episodes with AI hosts         │
│                                         │
│ ┌─────────────────────────────────────┐│
│ │  📄 DOCUMENT UPLOAD                 ││
│ │                                     ││
│ │  [No document selected]             ││
│ │                                     ││
│ │  ┌─────────────────────────────┐   ││
│ │  │  [📁 Choose Document]       │   ││
│ │  └─────────────────────────────┘   ││
│ │                                     ││
│ │  Supported: PDF, DOC, DOCX, TXT    ││
│ │  Max size: 50 MB                   ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │  🎚️ QUALITY SETTINGS                ││
│ │                                     ││
│ │  Select audio quality:              ││
│ │                                     ││
│ │  ○ Basic (Faster, Lower Quality)   ││
│ │  ⦿ Standard (Recommended)           ││
│ │  ○ Premium (Best Quality)           ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │  ⏱️ LENGTH SETTINGS                  ││
│ │                                     ││
│ │  Podcast duration:                  ││
│ │                                     ││
│ │  ○ Short (5-10 min)                ││
│ │  ⦿ Average (15-20 min)              ││
│ │  ○ Long (25-30 min)                ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │  💰 COST ESTIMATE                   ││
│ │                                     ││
│ │  Document: "Biology Notes.pdf"      ││
│ │  Pages: 25                          ││
│ │  Quality: Standard                  ││
│ │  Length: Average (15-20 min)        ││
│ │                                     ││
│ │  Estimated Cost: $2.50              ││
│ │  Processing Time: ~5 minutes        ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌───────────────────────────────────── │
│ │  [🎬 Generate Podcast] ████          ││ ← Loading
│ └─────────────────────────────────────┘│
│                                         │
│ [Bottom padding]                        │
│                                         │
└─────────────────────────────────────────┘
         ┌────────────────────────┐
         │  🏠  📚  🎙️  🤖  📝  📖 │  ← Active: Podcast
         └────────────────────────┘
```

### Every Podcast Generator Element

#### **Header Section:**

**Title Area:**
- **Icon:** 🎙️ (large microphone icon with pulse animation)
- **Title:** "AI Podcast Generator"
- **Style:** Gradient text, bold, large
- **Position:** Top left

**Library Button:** (Top Right)
- **Icon:** 📚 (book icon)
- **Text:** "Library"
- **Style:** Glassmorphic button
- **Action:** Navigates to `AppRouter.podcastLibraryRoute`
- **Destination:** Podcast Library Screen
- **Badge:** Shows count of generated podcasts

**Subtitle:**
- Text: "Transform your notes into engaging podcast episodes with AI hosts"
- Style: White text, 70% opacity
- Position: Below title

#### **Section 1: Document Upload Card**

**Card Container:**
- Glassmorphic design
- Rounded corners (16px)
- Padding: 20px

**Content:**

1. **Section Title:**
   - Text: "📄 DOCUMENT UPLOAD"
   - Bold, uppercase

2. **Document Preview Area:**
   
   **No Document State:**
   ```
   ┌──────────────────────┐
   │                      │
   │   📄 (Gray Icon)     │
   │                      │
   │ No document selected │
   │                      │
   └──────────────────────┘
   ```
   
   **Document Selected State:**
   ```
   ┌──────────────────────┐
   │  📄 Biology Notes    │
   │  25 pages • 2.3 MB   │
   │                      │
   │  [✓] Ready           │
   │  [✕ Remove]          │
   └──────────────────────┘
   ```

3. **Choose Document Button:**
   - **Icon:** 📁 (folder icon)
   - **Text:** "Choose Document"
   - **Style:** Primary color button, full width
   - **Action:** Calls `_pickDocument()`
   
   - **File Picker Flow:**
     1. Opens native file picker
     2. **Allowed Types:**
        - PDF (.pdf)
        - Word (.doc, .docx)
        - Text (.txt)
     3. **Max Size:** 50 MB
     4. **Selection:**
        - User selects file
        - File info extracted:
          - Name
          - Size (bytes)
          - Path
     5. **Updates State:**
        - `_selectedFile = File(path)`
        - `_fileName = name`
        - `_fileSize = size`
     6. **UI Updates:**
        - Shows file preview
        - Enables generate button
        - Updates cost estimate

4. **Supported Formats Info:**
   - Text: "Supported: PDF, DOC, DOCX, TXT"
   - Style: Small, gray text
   - Position: Below button

5. **Size Limit:**
   - Text: "Max size: 50 MB"
   - Style: Small, gray text

**Remove Document Button:** (when file selected)
- **Icon:** ✕ (close icon)
- **Position:** Top right of preview
- **Action:**
  - Clears `_selectedFile`
  - Resets to "No document" state
  - Disables generate button

#### **Section 2: Quality Settings Card**

**Card Title:**
- Text: "🎚️ QUALITY SETTINGS"
- Bold, uppercase

**Quality Options:** (Radio Button Group)

```
○ Basic (Faster, Lower Quality)
  • Processing: ~2 minutes
  • Cost: $1.00
  • Voice: Standard TTS
  
⦿ Standard (Recommended)
  • Processing: ~5 minutes
  • Cost: $2.50
  • Voice: Enhanced TTS
  • Features: Music, transitions
  
○ Premium (Best Quality)
  • Processing: ~10 minutes
  • Cost: $5.00
  • Voice: Professional AI
  • Features: Music, SFX, intro/outro
```

**Each Option Card:**

1. **Radio Button:**
   - Type: Material Radio
   - Selected: Filled circle (⦿)
   - Unselected: Empty circle (○)
   - Color: Primary theme color

2. **Quality Name:**
   - Bold text
   - Subtitle in parentheses

3. **Feature List:**
   - Bullet points with details
   - Processing time
   - Cost estimate
   - Voice quality
   - Additional features

**Selection:**
- **State Variable:** `_selectedQuality` (enum)
- **Options:**
  - `PodcastQuality.basic`
  - `PodcastQuality.standard` (default)
  - `PodcastQuality.premium`
- **Action on Tap:**
  - Updates `_selectedQuality`
  - Triggers rebuild
  - Updates cost estimate
  - Haptic feedback

#### **Section 3: Length Settings Card**

**Card Title:**
- Text: "⏱️ LENGTH SETTINGS"
- Bold, uppercase

**Length Options:** (Radio Button Group)

```
○ Short (5-10 min)
  • Best for: Quick review
  • Content: Key points only
  • Pages: ~5-10
  
⦿ Average (15-20 min)
  • Best for: Standard learning
  • Content: Comprehensive
  • Pages: ~10-25
  
○ Long (25-30 min)
  • Best for: Deep dive
  • Content: Detailed analysis
  • Pages: ~25-50
```

**Each Option:**

1. **Radio Button:** Same as quality section

2. **Length Label:**
   - Bold text with duration
   - Subtitle: "Best for: X"

3. **Details:**
   - Content coverage description
   - Suitable page count
   - Use case examples

**Selection:**
- **State Variable:** `_selectedLength` (enum)
- **Options:**
  - `PodcastLength.short`
  - `PodcastLength.average` (default)
  - `PodcastLength.long`
- **Action on Tap:**
  - Updates `_selectedLength`
  - Triggers rebuild
  - Updates cost estimate
  - Adjusts processing time

#### **Section 4: Cost Estimate Card**

**Card Title:**
- Text: "💰 COST ESTIMATE"
- Bold, uppercase

**Estimate Display:**

```
┌────────────────────────────────┐
│ Document: "Biology Notes.pdf"  │
│ Pages: 25                      │
│ Quality: Standard              │
│ Length: Average (15-20 min)    │
│                                │
│ ──────────────────────────     │
│                                │
│ Estimated Cost: $2.50          │
│ Processing Time: ~5 minutes    │
│                                │
│ Your Balance: $10.00           │
│ Remaining: $7.50               │
└────────────────────────────────┘
```

**Information Rows:**

1. **Document Name:**
   - Shows selected file name
   - Truncated if too long

2. **Page Count:**
   - Extracted from document metadata
   - Used for cost calculation

3. **Selected Quality:**
   - Shows chosen quality level
   - Updates when quality changes

4. **Selected Length:**
   - Shows chosen duration range
   - Updates when length changes

5. **Divider Line:**
   - Visual separator
   - Dashed line

6. **Cost Display:**
   - **Large Text:** "$2.50"
   - **Color:** Primary color
   - **Calculation:**
     - Base cost: $1.00
     - + Quality multiplier (1x, 2.5x, 5x)
     - + Length multiplier (0.5x, 1x, 1.5x)
     - + Page count factor
   - **Updates:** Real-time with settings

7. **Processing Time:**
   - Estimated duration
   - Based on quality + length + pages
   - Format: "~X minutes"

8. **Balance Display:**
   - Shows user's current credits
   - Remaining after generation
   - Warning if insufficient funds

**Insufficient Balance Warning:**
```
⚠️ Insufficient Balance
Add $5.00 to generate this podcast
[Add Credits]
```

#### **Section 5: Generate Button**

**Normal State:**
```
┌──────────────────────────────┐
│  [🎬 Generate Podcast]       │
└──────────────────────────────┘
```

**Properties:**
- **Icon:** 🎬 (movie clapper board)
- **Text:** "Generate Podcast"
- **Style:** Large, full-width button
- **Color:** Primary gradient
- **Enabled When:**
  - Document selected ✓
  - Sufficient balance ✓
  - No ongoing generation ✓

**Loading State:**
```
┌──────────────────────────────┐
│  [Processing... ████░░░ 60%] │
└──────────────────────────────┘
```

**Loading UI:**
- CircularProgressIndicator
- Text: "Processing..."
- Progress bar showing stages:
  - Uploading document (0-20%)
  - Analyzing content (20-40%)
  - Generating script (40-60%)
  - Creating audio (60-80%)
  - Adding music & effects (80-100%)

**Action Flow (_generatePodcast):**

1. **Validation:**
   - Check document selected
   - Check sufficient balance
   - Check network connection

2. **Set Loading State:**
   - `setState(() => _isUploading = true)`
   - Disables button
   - Shows progress indicator

3. **Upload Document:**
   - Calls `_podcastService.uploadDocument(_selectedFile, _fileName)`
   - Uploads to Firebase Storage
   - Returns: `documentUrl`
   - Progress: 0-20%

4. **Create Podcast:**
   - Calls `_podcastService.createPodcast()`
   - Parameters:
     - `documentUrl`: From step 3
     - `documentName`: File name
     - `title`: Auto-generated from file
     - `quality`: `_selectedQuality`
     - `length`: `_selectedLength`
   - Backend Process:
     - Extracts text from document
     - AI analyzes content
     - Generates conversational script
     - Creates audio with TTS
     - Adds music, intro, outro
     - Saves to Firebase Storage
   - Returns: `podcastId`
   - Progress: 20-100%

5. **Navigation:**
   - Podcast creation triggers
   - Shows success toast
   - Navigates to `AppRouter.podcastPlayerRoute`
   - Passes `podcastId` as argument
   - Opens Podcast Player Screen

6. **Error Handling:**
   - **Network Error:** "Check your internet connection"
   - **Upload Error:** "Failed to upload document"
   - **Processing Error:** "Podcast generation failed"
   - **Quota Error:** "Daily limit reached"
   - Shows SnackBar with error
   - Red background
   - Returns to normal state

7. **Reset State:**
   - `setState(() => _isUploading = false)`
   - Re-enables button

**Success Flow:**
```
Document Selected
     ↓
Settings Configured
     ↓
Generate Button Clicked
     ↓
Upload to Firebase Storage
     ↓
AI Content Analysis
     ↓
Script Generation
     ↓
Audio Synthesis
     ↓
Music & Effects
     ↓
Save to Database
     ↓
Navigate to Player
     ↓
Start Playback
```

---

## 🤖 AI Tutor Module

### AI TUTOR MAIN SCREEN (`ai_tutor_main_screen.dart`)

**Location:** Bottom Nav → AI Tutor Button (🤖)

**Purpose:** Unified AI chat interface with multiple modes for personalized learning

**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│ [← Back]  AI Assistant          [⚙️]    │
├─────────────────────────────────────────┤
│                                         │
│  [Chat History Scrollable]              │
│                                         │
│  ┌─────────────────────────────┐       │
│  │ 👤 You:                     │       │
│  │ Explain photosynthesis      │       │
│  └─────────────────────────────┘       │
│                                         │
│  ┌─────────────────────────────┐       │
│  │ 🤖 AI Tutor:                │       │
│  │ Photosynthesis is the      │       │
│  │ process by which plants... │       │
│  │                             │       │
│  │ [📋 Copy] [🔊 Read] [⭐]   │       │
│  └─────────────────────────────┘       │
│                                         │
│  [Quick Suggestions]                    │
│  [Explain] [Quiz Me] [Examples]        │
│                                         │
├─────────────────────────────────────────┤
│ [📎] [Type your question...]    [🎤][➤]│
└─────────────────────────────────────────┘
```

### Every AI Tutor Element

#### **App Bar:**

**Back Button:**
- Icon: ← arrow_back
- Action: Navigates back to dashboard
- Route: `Navigator.pushNamedAndRemoveUntil('/dashboard')`
- Clears chat state

**Title:**
- Text: "AI Assistant"
- Style: Gradient text effect
- Font: Bold headline2

**Settings Button:**
- Icon: ⚙️ (settings icon)
- Opens: AI Settings Dialog
- Options:
  - AI Model selection (GPT-4, Claude, Gemini)
  - Response length (Short/Medium/Long)
  - Teaching style (Patient/Challenging/Socratic)
  - Voice settings
  - Clear conversation history

#### **Chat Interface:**

**Message Types:**

1. **User Messages:**
```
┌──────────────────────┐
│ 👤 You:              │
│ [Your question]      │
│ 2:30 PM             │
└──────────────────────┘
```

**Properties:**
- **Alignment:** Right side
- **Background:** Light blue bubble
- **Avatar:** User profile picture (circular)
- **Timestamp:** Bottom right
- **Max Width:** 80% of screen

2. **AI Messages:**
```
┌──────────────────────┐
│ 🤖 AI Tutor:         │
│ [AI response with]   │
│ formatted text,      │
│ **bold**, *italic*   │
│ • Bullet points      │
│ 1. Numbered lists    │
│                      │
│ ```code blocks```    │
│                      │
│ [📋Copy][🔊Read][⭐] │
│ 2:30 PM             │
└──────────────────────┘
```

**Properties:**
- **Alignment:** Left side
- **Background:** Dark glassmorphic bubble
- **Avatar:** 🤖 AI icon (animated pulse)
- **Formatting:** 
  - Markdown rendering
  - Syntax highlighting for code
  - Math equations (LaTeX support)
  - Tables
  - Images (if generated)
- **Actions Bar:**
  - **📋 Copy Button:**
    - Copies response to clipboard
    - Shows toast: "Copied to clipboard"
    - Haptic feedback
  
  - **🔊 Read Aloud Button:**
    - Text-to-speech reads response
    - Pause/Resume controls
    - Speed adjustment
    - Highlights text as read
  
  - **⭐ Bookmark Button:**
    - Saves response to favorites
    - Creates flashcard from content
    - Adds to study notes
    - Confirmation toast

**Typing Indicator:**
When AI is responding:
```
┌──────────────────────┐
│ 🤖 AI Tutor:         │
│ ● ● ●  Thinking...   │
└──────────────────────┘
```

- **Animation:** Pulsing dots
- **Duration:** Until response arrives
- **Color:** Primary theme color

**Loading States:**
- Initial load: "Initializing AI..."
- Generating response: "Thinking..."
- Streaming response: Text appears word-by-word
- Error: Red error message with retry button

#### **Quick Suggestions:**

Contextual buttons that appear below last AI response:

```
┌─────────────────────────────────┐
│ [📝 Explain More]               │
│ [❓ Quiz Me]                    │
│ [💡 Give Examples]              │
│ [🔍 Deep Dive]                  │
│ [📊 Show Diagram]               │
└─────────────────────────────────┘
```

**Each Suggestion Button:**
- **Tap:** Sends pre-formatted question to AI
- **Examples:**
  - "Explain More" → "Can you explain that in more detail?"
  - "Quiz Me" → "Create 5 practice questions on this topic"
  - "Give Examples" → "Provide 3 real-world examples"
  - "Deep Dive" → "Explain the underlying concepts"
  - "Show Diagram" → "Create a visual diagram of this"

- **Dynamic:** Changes based on conversation context
- **Personalized:** Learns from user preferences

#### **Input Area:**

**Bottom Bar Layout:**
```
┌────────────────────────────────────┐
│ [📎] [Type your question...] [🎤][➤]│
└────────────────────────────────────┘
```

**Components:**

1. **📎 Attachment Button:**
   - Opens: File picker
   - **Options:**
     - Upload image (photo of problem/diagram)
     - Upload PDF/document
     - Take photo (camera)
     - Select from gallery
   - **Supported:**
     - Images: JPG, PNG, WebP
     - Documents: PDF
     - Max size: 10 MB
   - **Action:**
     - Uploads to Firebase Storage
     - Sends URL to AI
     - AI analyzes visual content
     - Provides explanation

2. **Text Input Field:**
   - **Placeholder:** "Type your question..."
   - **Features:**
     - Multi-line support
     - Auto-expand (max 5 lines)
     - Auto-focus
     - Rich text input
   - **Shortcuts:**
     - Enter: Send message
     - Shift+Enter: New line
   - **Character limit:** 2000 characters
   - **Shows:** Character count when >1800

3. **🎤 Voice Input Button:**
   - **Tap:** Starts voice recording
   - **Hold:** Records while holding
   - **Release:** Stops and transcribes
   - **Visual:**
     - Pulsing red circle when recording
     - Waveform animation
     - Timer showing duration
   - **Backend:**
     - Records audio using device microphone
     - Sends to Google Speech-to-Text API
     - Transcribes to text
     - Fills input field
     - User can edit before sending
   - **Cancel:** Swipe down while recording

4. **➤ Send Button:**
   - **Icon:** Arrow right (➤)
   - **States:**
     - **Disabled:** Gray (when input empty)
     - **Enabled:** Primary color (with pulse)
   - **Action:**
     - Validates input
     - Adds user message to chat
     - Sends to AI service
     - Clears input field
     - Scrolls to bottom
   - **Loading:**
     - Changes to spinning loader
     - Disables during AI response

#### **AI Modes:**

The unified chat supports multiple interaction modes:

**1. General Q&A Mode (Default):**
- Ask any question
- Get detailed explanations
- Follow-up questions supported
- Context-aware responses

**2. Practice Mode:**
- Request: "Quiz me on [topic]"
- AI generates practice questions
- Immediate feedback
- Difficulty adapts to performance
- Tracks progress

**3. Problem Solving Mode:**
- Upload problem image
- Step-by-step solutions
- Multiple solution methods
- Explanation of each step

**4. Study Guide Mode:**
- Request: "Create study guide for [topic]"
- Comprehensive notes
- Key concepts highlighted
- Practice questions included
- Exportable to PDF

**5. Socratic Mode:**
- Request: "Teach me Socratically"
- AI asks guiding questions
- User discovers answers
- Develops critical thinking
- No direct answers initially

**6. Exam Prep Mode:**
- Request: "Prepare me for [exam]"
- Mock exam questions
- Timed practice
- Performance analysis
- Weak spot identification

#### **Context & Memory:**

**Conversation History:**
- Saved to Firestore
- Persists across sessions
- Accessible from any device
- Can be exported/deleted

**Context Retention:**
- AI remembers:
  - User's subjects
  - Learning style
  - Difficulty preferences
  - Previous questions
  - Weak spots
  - Study goals
- Uses context for:
  - Personalized responses
  - Relevant examples
  - Appropriate difficulty
  - Continued conversations

**Clear Conversation:**
- Button in settings
- Confirmation dialog:
  ```
  Clear Chat History?
  This will delete all messages
  and context.
  
  [Cancel] [Clear]
  ```
- Resets AI context
- Starts fresh conversation

#### **Backend Integration:**

**AI Service Router:**
```
User Input
    ↓
AI Router selects model
    ↓
┌─────────┬──────────┬──────────┐
│ GPT-4   │ Claude   │ Gemini   │
│ OpenAI  │ Anthropic│ Google   │
└─────────┴──────────┴──────────┘
    ↓
Response Processing
    ↓
Markdown Formatting
    ↓
Display to User
```

**Model Selection:**
- **GPT-4 (Default):**
  - Best for: General explanations
  - Strengths: Creative, detailed
  - Speed: Fast
  
- **Claude:**
  - Best for: Long-form content
  - Strengths: Accurate, safe
  - Speed: Medium
  
- **Gemini:**
  - Best for: Multi-modal (images)
  - Strengths: Visual analysis
  - Speed: Fast

**Cost Tracking:**
- Tracks API usage per user
- Monthly quotas
- Shows usage in settings
- Alerts when approaching limit

---

## 📝 Exams Module

### EXAMS SCREEN (`exams_screen.dart`)

**Location:** Bottom Nav → Exams Button (📝)

**Purpose:** Practice exams, mock tests, and performance tracking

**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│  EXAMS                          [🔄]    │
│ [Practice][Upcoming][History]           │
├─────────────────────────────────────────┤
│                                         │
│ ┌─────────────────────────────────────┐│
│ │  QUICK PRACTICE                     ││
│ │                                     ││
│ │  Take a practice exam to test      ││
│ │  your knowledge                     ││
│ │                                     ││
│ │  [🎯 Generate Practice Exam]       ││
│ └─────────────────────────────────────┘│
│                                         │
│  SUBJECT-BASED EXAMS                    │
│ ┌───────────┐  ┌───────────┐          │
│ │ 📐 Math   │  │ ⚗️ Chem   │          │
│ │ Exam      │  │ Exam      │          │
│ │ 50 Qs     │  │ 40 Qs     │          │
│ │ 90 min    │  │ 60 min    │          │
│ │ [Start→]  │  │ [Start→]  │          │
│ └───────────┘  └───────────┘          │
│                                         │
│  RECENT EXAMS                           │
│ ┌─────────────────────────────────────┐│
│ │ 📊 Calculus Final                   ││
│ │ Score: 85/100 • 2 days ago         ││
│ │ Passed ✓ • 85% accuracy            ││
│ │ [View Results →]                    ││
│ └─────────────────────────────────────┘│
│                                         │
│ [Bottom padding]                        │
│                                         │
└─────────────────────────────────────────┘
         ┌────────────────────────┐
         │  🏠  📚  🎙️  🤖  📝  📖 │  ← Active: Exams
         └────────────────────────┘
```

### Every Exams Screen Element

#### **Tab Bar:**

Three tabs for different exam views:

1. **Practice Tab:**
   - AI-generated practice exams
   - Subject-specific tests
   - Quick quizzes
   - Adaptive difficulty

2. **Upcoming Tab:**
   - Scheduled exams
   - Countdown timers
   - Study reminders
   - Preparation status

3. **History Tab:**
   - Past exam results
   - Performance trends
   - Score analytics
   - Review mistakes

#### **Practice Tab:**

**Quick Practice Card:**
- **Title:** "QUICK PRACTICE"
- **Description:** "Take a practice exam to test your knowledge and improve your skills."
- **Generate Button:**
  - Icon: 🎯
  - Text: "Generate Practice Exam"
  - Action: `_generatePracticeExam()`
  - **Flow:**
    1. Shows loading dialog
    2. AI analyzes weak spots
    3. Generates 20-question exam
    4. Balanced difficulty
    5. Navigates to exam taking screen

**Subject-Based Exams Grid:**
2-column grid of subject cards

**Each Subject Exam Card:**
```
┌───────────────────┐
│  📐 Mathematics    │
│  Practice Exam     │
│                   │
│  50 Questions     │
│  90 minutes       │
│                   │
│  Difficulty: ⭐⭐⭐│
│  Last: 85% (3d)   │
│                   │
│  [Start Exam →]   │
└───────────────────┘
```

**Card Elements:**
1. **Subject Icon:** Large emoji
2. **Subject Name:** Bold title
3. **Exam Type:** "Practice Exam"
4. **Question Count:** Number of questions
5. **Time Limit:** Duration in minutes
6. **Difficulty:** Star rating (1-5)
7. **Last Score:** Previous attempt (if any)
8. **Start Button:**
   - Opens exam configuration dialog
   - Options:
     - Difficulty level
     - Question count
     - Time limit
     - Question types
   - Starts exam

**Exam Configuration Dialog:**
```
┌─────────────────────────────┐
│ Configure Exam              │
├─────────────────────────────┤
│ Difficulty:                 │
│ ○ Easy  ⦿ Medium  ○ Hard   │
│                             │
│ Questions: [25▼]            │
│ Time Limit: [60 min▼]      │
│                             │
│ Question Types:             │
│ ☑ Multiple Choice           │
│ ☑ True/False                │
│ ☐ Short Answer              │
│ ☐ Essay                     │
│                             │
│ [Cancel]  [Start Exam]      │
└─────────────────────────────┘
```

#### **Upcoming Tab:**

Shows scheduled/upcoming exams

**Exam Card:**
```
┌─────────────────────────────────────┐
│ 📅 Biology Midterm                  │
│                                     │
│ Date: Nov 25, 2025 at 2:00 PM      │
│ ⏰ In 7 days, 4 hours               │
│                                     │
│ Duration: 120 minutes               │
│ Questions: 100                      │
│ Format: Multiple Choice + Essay    │
│                                     │
│ 📊 Preparation Status:              │
│ ████████░░ 80% Ready                │
│                                     │
│ Topics to Review:                   │
│ • Cell Division (weak)              │
│ • Genetics (needs review)           │
│                                     │
│ [Set Reminder] [Study Plan →]      │
└─────────────────────────────────────┘
```

**Card Actions:**
- **Set Reminder:** Creates notification
- **Study Plan:** Opens AI-generated study schedule

#### **History Tab:**

Past exam results

**Each Result Card:**
```
┌─────────────────────────────────────┐
│ 📊 Calculus Final                   │
│ Taken: 2 days ago                   │
│                                     │
│ Score: 85/100 (85%)                 │
│ Grade: B+ ✓ Passed                  │
│                                     │
│ Performance:                        │
│ • Time: 75/90 min                   │
│ • Accuracy: 85%                     │
│ • Questions: 42/50 correct          │
│                                     │
│ Strengths:                          │
│ ✓ Derivatives (95%)                 │
│ ✓ Integrals (90%)                   │
│                                     │
│ Weak Areas:                         │
│ ✗ Related Rates (60%)               │
│ ✗ Optimization (65%)                │
│                                     │
│ [View Results] [Review Mistakes]    │
└─────────────────────────────────────┘
```

**Buttons:**
- **View Results:** Full exam review
- **Review Mistakes:** Flashcards for incorrect answers

### EXAM TAKING SCREEN (`exam_taking_screen.dart`)

**Full-screen immersive exam experience**

**Layout:**
```
┌─────────────────────────────────────────┐
│ [?] Calculus Exam    ⏱️ 45:23    [✕]   │
├─────────────────────────────────────────┤
│ Question 15/50              [Flag 🚩]   │
│ ──────────────────                      │
│                                         │
│ What is the derivative of sin(x)?      │
│                                         │
│ ○ A) cos(x)                            │
│ ○ B) -cos(x)                           │
│ ○ C) tan(x)                            │
│ ○ D) -sin(x)                           │
│                                         │
│                                         │
│                                         │
│ [Calculator] [Scratch Pad]              │
│                                         │
├─────────────────────────────────────────┤
│ [← Previous]           [Next →]         │
│                                         │
│ [Questions: •••●●○○○○○]                 │
│  Answered: 14  Flagged: 2  Left: 36    │
└─────────────────────────────────────────┘
```

**Every Element:**

1. **Top Bar:**
   - **Question Icon:** Help/info
   - **Exam Title:** Current exam name
   - **Timer:** ⏱️ Counts down
     - Warning at 5 minutes (yellow)
     - Critical at 1 minute (red)
     - Auto-submit at 0:00
   - **Exit Button:** Shows confirmation

2. **Question Header:**
   - **Progress:** "Question X/Y"
   - **Flag Button:** 🚩 Mark for review
     - Toggles flag state
     - Highlighted in question list

3. **Question Content:**
   - **Text:** Clear, large font
   - **Images:** If included
   - **Formatting:** Supports math, code

4. **Answer Options:**
   - **Multiple Choice:** Radio buttons
   - **Multiple Select:** Checkboxes
   - **True/False:** Two large buttons
   - **Short Answer:** Text input field
   - **Selection:** Highlights chosen answer

5. **Tools:**
   - **Calculator:**
     - Scientific calculator
     - Opens in overlay
     - Supports complex functions
   - **Scratch Pad:**
     - Drawing canvas
     - Note-taking area
     - Saved with exam

6. **Navigation:**
   - **Previous Button:** Go to previous question
   - **Next Button:** Advance to next
   - **Question Grid:** Visual overview
     - Green dot (●): Answered
     - Red dot (●): Flagged
     - Gray circle (○): Unanswered
     - Tap to jump to question

7. **Summary Bar:**
   - Answered count
   - Flagged count
   - Remaining count

**Submit Exam:**
Shows review screen before final submission

```
┌─────────────────────────────────────┐
│ Review Your Exam                    │
├─────────────────────────────────────┤
│ Total Questions: 50                 │
│ Answered: 48                        │
│ Unanswered: 2 ⚠️                    │
│ Flagged for Review: 3               │
│                                     │
│ Unanswered Questions:               │
│ • Question 23                       │
│ • Question 41                       │
│                                     │
│ ⚠️ You have unanswered questions    │
│                                     │
│ [Review] [Submit Anyway]            │
└─────────────────────────────────────┘
```

---

## 📖 Review & Retention System

### RETENTION REVIEW SCREEN (`retention_review_screen.dart`)

**Location:** Bottom Nav → Review Button (📖)

**Purpose:** Spaced repetition system for long-term retention

**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│  REVIEW & RETENTION             [🔄]    │
│ [Due][Weak Spots][Failed][Schedule][📊]│
├─────────────────────────────────────────┤
│                                         │
│  📅 DUE TODAY: 12 items                 │
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ ⏰ SPACED REPETITION DUE            ││
│ │                                     ││
│ │ Calculus - Integration              ││
│ │ Last reviewed: 7 days ago           ││
│ │ Mastery: 78% → Target: 90%          ││
│ │                                     ││
│ │ [Review Now →]                      ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ ⚠️ WEAK SPOT ALERT                  ││
│ │                                     ││
│ │ Chemistry - Organic Reactions       ││
│ │ Performance declining: 65% → 58%    ││
│ │ Recommended: 20 min practice        ││
│ │                                     ││
│ │ [Practice Now →]                    ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ ❌ FAILED EXAM SECTIONS             ││
│ │                                     ││
│ │ Biology Midterm - Cell Division     ││
│ │ 3/10 questions missed               ││
│ │ Common mistake: Mitosis vs Meiosis  ││
│ │                                     ││
│ │ [Review Questions →]                ││
│ └─────────────────────────────────────┘│
│                                         │
│  UPCOMING REVIEWS                       │
│  Tomorrow: 8 items                      │
│  This Week: 23 items                    │
│  Next Week: 15 items                    │
│                                         │
│ [Bottom padding]                        │
│                                         │
└─────────────────────────────────────────┘
         ┌────────────────────────┐
         │  🏠  📚  🎙️  🤖  📝  📖 │  ← Active: Review
         └────────────────────────┘
```

### Every Review Screen Element

#### **Tab Bar:**

5 tabs for comprehensive review management:

1. **Due Tab:**
   - Items due today
   - Spaced repetition schedule
   - Priority sorting

2. **Weak Spots Tab:**
   - AI-identified weak areas
   - Declining performance
   - Recommended practice

3. **Failed Tab:**
   - Failed exam questions
   - Incorrect flashcards
   - Targeted review

4. **Schedule Tab:**
   - Calendar view
   - Upcoming reviews
   - Study planning

5. **📊 Analytics Tab:**
   - Mastery trends
   - Retention rates
   - Performance graphs

#### **Spaced Repetition Algorithm:**

**How It Works:**
```
New Material
    ↓
First Review: After 1 day
    ↓
Performance Check
    ↓
┌────────┬────────┬────────┐
│ Easy   │ Good   │ Hard   │
│ +4 days│ +2 days│ +1 day │
└────────┴────────┴────────┘
    ↓
Next Review Scheduled
    ↓
Repeat with increasing intervals
```

**Interval Calculation:**
- Based on performance (Easy/Good/Hard)
- Adapts to retention strength
- Optimizes review timing
- Prevents over-studying

**Mastery Levels:**
- 0-40%: ❌ Needs Attention (Red)
- 40-60%: ⚠️ Developing (Yellow)
- 60-80%: ✓ Competent (Blue)
- 80-95%: ✓✓ Proficient (Green)
- 95-100%: 🏆 Mastered (Gold)

#### **Due Today Card:**

```
┌─────────────────────────────────────┐
│ ⏰ Calculus - Integration           │
│                                     │
│ ⏱️ Due: Today                       │
│ 📅 Last Reviewed: 7 days ago        │
│ 🎯 Current Mastery: 78%             │
│ 🎯 Target: 90%                      │
│                                     │
│ Interval History:                   │
│ 1d → 2d → 4d → 7d → [Today]        │
│                                     │
│ Estimated time: 10 minutes          │
│                                     │
│ [Review Now →]   [Postpone 1d]     │
└─────────────────────────────────────┘
```

**Review Now Button:**
- Opens flashcard review session
- Only shows cards due for review
- Tracks performance
- Updates next review date
- Adjusts mastery level

**Postpone Button:**
- Delays review by 1 day
- Penalty: Mastery decreases slightly
- Confirmation required
- Tracks postponement count

#### **Weak Spot Alert Card:**

AI-identified areas needing attention

```
┌─────────────────────────────────────┐
│ ⚠️ Chemistry - Organic Reactions    │
│                                     │
│ 📉 Performance Trend:               │
│ Week 1: 75%                         │
│ Week 2: 68%                         │
│ Week 3: 65%                         │
│ Week 4: 58% ⚠️ Declining            │
│                                     │
│ AI Analysis:                        │
│ "Confusion between SN1 and SN2      │
│  mechanisms. Recommend focused      │
│  practice on reaction conditions."  │
│                                     │
│ Recommended Action:                 │
│ • 20 min targeted practice          │
│ • Review key differences            │
│ • Take practice quiz                │
│                                     │
│ [Start Practice →] [Watch Video]   │
└─────────────────────────────────────┘
```

**Start Practice:**
- Opens adaptive practice session
- Focuses on weak sub-topics
- Difficulty adjusts to performance
- Provides immediate feedback

**Watch Video:**
- Opens curated video explanation
- YouTube/Khan Academy integration
- Relevant to weak spot
- Adds to watch history

#### **Failed Exam Section Card:**

Review mistakes from past exams

```
┌─────────────────────────────────────┐
│ ❌ Biology Midterm                  │
│ Topic: Cell Division                │
│                                     │
│ Failed Questions: 3/10              │
│                                     │
│ Q: What occurs in Prophase I?      │
│ ✗ Your answer: Sister chromatids   │
│   separate                          │
│ ✓ Correct: Homologous chromosomes  │
│   pair up (synapsis)                │
│                                     │
│ Common Mistake:                     │
│ Confusing Mitosis with Meiosis I    │
│                                     │
│ Review Materials:                   │
│ • Flashcards: 12 cards              │
│ • Video: "Meiosis Explained"        │
│ • Practice Quiz: 20 questions       │
│                                     │
│ [Review All →] [Create Flashcards] │
└─────────────────────────────────────┘
```

**Review All:**
- Shows all failed questions
- Detailed explanations
- Related concept links
- Can retry questions

**Create Flashcards:**
- Auto-generates flashcards from mistakes
- Adds to spaced repetition system
- Schedules for review

#### **Calendar View (Schedule Tab):**

```
┌─────────────────────────────────────┐
│      November 2025                  │
│  S  M  T  W  T  F  S               │
│              1  2●                  │
│  3  4● 5  6  7  8  9               │
│ 10 11 12 13 14●15 16               │
│ 17 18●19 20 21 22 23               │
│ 24 25 26 27 28 29 30               │
│                                     │
│ Legend:                             │
│ ● Reviews due (5)                   │
│ ● High priority (2)                 │
│                                     │
│ Today's Schedule:                   │
│ 9:00 AM - Math Review               │
│ 2:00 PM - Chemistry Practice        │
│ 4:00 PM - Biology Flashcards        │
│                                     │
│ [Add Review Session]                │
└─────────────────────────────────────┘
```

**Interactive Calendar:**
- Tap date: Shows reviews scheduled
- Color-coded by priority
- Syncs with device calendar
- Push notifications for reminders

---

## ⚔️ Battle Arena

### BATTLE MAIN SCREEN (`battle_main_screen.dart`)

**Location:** Dashboard → Battle Arena Button (⚔️)

**Purpose:** Competitive multiplayer quiz battles

**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│ BATTLE ARENA                            │
│[Battles][Discovery][Practice][🏆][👁️]  │
├─────────────────────────────────────────┤
│                                         │
│  YOUR BATTLE STATS                      │
│  ⚔️ Rank: #45   🏆 Win Rate: 73%       │
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ 🎮 QUICK MATCH                      ││
│ │                                     ││
│ │ Find an opponent instantly          ││
│ │                                     ││
│ │ Subject: [Mathematics ▼]            ││
│ │ Difficulty: [Medium ▼]              ││
│ │                                     ││
│ │ [⚡ Quick Battle]                    ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ 🎯 RECOMMENDED OPPONENTS            ││
│ │                                     ││
│ │ Alex_92 • Level 15 • 95% Match     ││
│ │ [Challenge →]                       ││
│ │                                     ││
│ │ Sarah_K • Level 14 • 92% Match     ││
│ │ [Challenge →]                       ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ 📊 ACTIVE BATTLES                   ││
│ │                                     ││
│ │ vs. Mike_88 • Physics               ││
│ │ Question 5/10 • Your turn!          ││
│ │ [Continue →]                        ││
│ └─────────────────────────────────────┘│
│                                         │
│  RECENT BATTLES                         │
│  ✓ Won vs. Emma_99 (+50 XP)            │
│  ✗ Lost vs. John_77 (-10 XP)           │
│                                         │
│ [Bottom padding]                        │
│                                         │
└─────────────────────────────────────────┘
```

### Every Battle Element

#### **Battle Tabs:**

1. **Battles:** Active and pending battles
2. **Discovery:** Find opponents
3. **Practice:** Solo practice mode
4. **🏆 Tournaments:** Competitive events
5. **👁️ Spectate:** Watch live battles

#### **Quick Match:**

**Subject Selector:**
- Dropdown list of all subjects
- Shows user's subjects first
- Can select any subject

**Difficulty Selector:**
- Easy: Questions below user level
- Medium: At user level (default)
- Hard: Above user level

**Quick Battle Button:**
- Matchmaking algorithm finds opponent
- Criteria:
  - Similar skill level (±200 XP)
  - Same subject
  - Same difficulty
  - Online now
- Matching screen:
  ```
  ┌─────────────────────┐
  │ Finding opponent... │
  │ [Spinner animation] │
  │                     │
  │ Searching players:  │
  │ Level 14-16         │
  │ Mathematics         │
  │                     │
  │ [Cancel]            │
  └─────────────────────┘
  ```
- **Found:** Navigates to waiting room
- **Timeout:** Suggests practice mode

#### **Challenge System:**

**Send Challenge:**
```
┌─────────────────────────────┐
│ Challenge Alex_92?          │
├─────────────────────────────┤
│ Level: 15                   │
│ Win Rate: 78%               │
│ Specialty: Mathematics      │
│                             │
│ Battle Settings:            │
│ Subject: [Mathematics ▼]    │
│ Questions: [10 ▼]           │
│ Time per Q: [30s ▼]         │
│                             │
│ Wager (optional):           │
│ □ 10 XP  □ 25 XP  □ 50 XP  │
│                             │
│ Message:                    │
│ [Ready to battle?]          │
│                             │
│ [Cancel] [Send Challenge]   │
└─────────────────────────────┘
```

**Receive Challenge:**
Push notification + in-app alert
```
┌─────────────────────────────┐
│ ⚔️ Battle Challenge!        │
│                             │
│ Sarah_K challenged you!     │
│                             │
│ Chemistry • 10 questions    │
│ Wager: 25 XP                │
│                             │
│ "Think you can beat me? 😎" │
│                             │
│ [Decline] [Accept]          │
└─────────────────────────────┘
```

### BATTLE SCREEN (`enhanced_battle_screen.dart`)

**Real-time competitive quiz**

```
┌─────────────────────────────────────────┐
│ YOU (78%) ████████░░ vs ⚔️ vs          │
│ ░░████████ (82%) OPPONENT               │
│                                         │
│ Round 5/10              ⏱️ 12s          │
├─────────────────────────────────────────┤
│                                         │
│ What is 2 + 2?                         │
│                                         │
│ [A] 3                                   │
│ [B] 4     ← You answered                │
│ [C] 5                                   │
│ [D] 22    ← Opponent answered           │
│                                         │
│ ✓ Correct! +10 XP                      │
│ Opponent: ✗ Wrong                      │
│                                         │
│ [Waiting for next question...]         │
│                                         │
│ SCORE: You 50 | Opponent 40            │
│                                         │
└─────────────────────────────────────────┘
```

**Every Battle Element:**

1. **Progress Bars:**
   - Shows both players' progress
   - Updates in real-time
   - Color indicates who's ahead

2. **Round Counter:** "Round X/Y"

3. **Timer:** ⏱️ Countdown per question
   - Starts at 30s (configurable)
   - Yellow at 10s
   - Red at 5s
   - Auto-submit at 0s

4. **Question:** Clear, large text

5. **Answer Options:**
   - 4 buttons (A, B, C, D)
   - Tap to select
   - Shows your selection immediately
   - Shows opponent's selection after both answer

6. **Feedback:**
   - ✓ Correct: Green check, +10 XP
   - ✗ Wrong: Red X, 0 XP
   - ⚡ Speed Bonus: +5 XP if fastest
   - Shows opponent's result

7. **Live Score:** Updates after each question

8. **Waiting State:**
   - "Waiting for next question..."
   - Shows when one player finishes first
   - 3-second transition to next

**Battle Results:**
```
┌─────────────────────────────────────┐
│       BATTLE RESULTS                │
│                                     │
│  🏆 VICTORY! 🏆                     │
│                                     │
│  Final Score:                       │
│  You: 85    Opponent: 70            │
│                                     │
│  Performance:                       │
│  • Questions: 8/10 correct          │
│  • Accuracy: 80%                    │
│  • Avg Time: 18s per question       │
│  • Speed Bonuses: 3                 │
│                                     │
│  Rewards:                           │
│  • +50 XP earned                    │
│  • +25 XP (wager won)               │
│  • Rank: #45 → #42                  │
│                                     │
│  [Rematch] [Exit] [Share]           │
└─────────────────────────────────────┘
```

---

## 👥 Groups & Social Features

### GROUPS SCREEN (`groups_screen.dart`)

**Location:** Dashboard → Groups Button (👫)

**Purpose:** Study groups, collaboration, group chat

**Complete Screen Layout:**

```
┌─────────────────────────────────────────┐
│ STUDY GROUPS            [🔍][+]         │
│ [My Groups] [Discover]                  │
├─────────────────────────────────────────┤
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ 📚 Calculus Study Group             ││
│ │ 24 members • 5 active now           ││
│ │                                     ││
│ │ Latest: Sarah: "Anyone understand   ││
│ │         chain rule?"                ││
│ │                                     ││
│ │ [Open →]                            ││
│ └─────────────────────────────────────┘│
│                                         │
│ ┌─────────────────────────────────────┐│
│ │ ⚗️ AP Chemistry                      ││
│ │ 156 members • Private               ││
│ │                                     ││
│ │ Admin: You                          ││
│ │ 12 new messages                     ││
│ │                                     ││
│ │ [Open →]                            ││
│ └─────────────────────────────────────┘│
│                                         │
│  SUGGESTED GROUPS                       │
│ ┌─────────────────────────────────────┐│
│ │ 🧬 Biology Nerds                    ││
│ │ 89 members • Public                 ││
│ │ "Study group for AP Bio"            ││
│ │ [Join →]                            ││
│ └─────────────────────────────────────┘│
│                                         │
│ [Bottom padding]                        │
│                                         │
└─────────────────────────────────────────┘
```

### Every Groups Element

**My Groups Tab:**
- Groups you've joined
- Sorted by activity
- Shows unread message count
- Quick access to chat

**Each Group Card:**
```
┌──────────────────────────┐
│ 📚 [Group Icon/Emoji]    │
│ Group Name               │
│                          │
│ X members • Y active     │
│ [Public/Private badge]   │
│                          │
│ Latest message preview   │
│ Sender: "Message text..."│
│                          │
│ [12 unread] ← Badge      │
│                          │
│ [Open] [Mute] [...]      │
└──────────────────────────┘
```

**Actions:**
- **Open:** Navigate to group chat
- **Mute:** Disable notifications
- **...  Menu:**
  - Group Info
  - Leave Group
  - Report Group

**Create Group Button (+):**
Opens Create Group Screen

```
┌─────────────────────────────┐
│ Create Study Group          │
├─────────────────────────────┤
│ Group Name:                 │
│ [Enter name...]             │
│                             │
│ Description:                │
│ [What's this group about?]  │
│                             │
│ Subject:                    │
│ [Mathematics ▼]             │
│                             │
│ Privacy:                    │
│ ○ Public (anyone can join)  │
│ ⦿ Private (invite only)     │
│                             │
│ Group Icon:                 │
│ [Choose emoji or image]     │
│                             │
│ [Cancel] [Create]           │
└─────────────────────────────┘
```

### GROUP CHAT SCREEN (`group_chat_screen.dart`)

**Real-time group messaging**

```
┌─────────────────────────────────────────┐
│ [←] Calculus Study Group    [👥][⚙️]   │
│ 24 members • 5 active                   │
├─────────────────────────────────────────┤
│                                         │
│  Sarah • 2:30 PM                        │
│  Anyone understand chain rule?          │
│  [👍2] [❤️1]                            │
│                                         │
│  You • 2:31 PM                          │
│  Yes! It's basically composition        │
│  of functions                           │
│  [Reply]                                │
│                                         │
│  Mike • 2:32 PM                         │
│  [📎 Image: chain_rule_example.jpg]     │
│  This helped me!                        │
│  [View] [Download]                      │
│                                         │
│  Sarah • 2:33 PM                        │
│  Thanks!! That makes sense now          │
│  [👍1]                                  │
│                                         │
│  [Emma is typing...]                    │
│                                         │
├─────────────────────────────────────────┤
│ [📎] [Type message...]      [🎤][➤]    │
└─────────────────────────────────────────┘
```

**Chat Features:**
- Real-time messaging
- Image/file sharing
- Voice messages
- Reactions (👍❤️😂😮😢)
- Reply to specific messages
- @mentions
- Message editing/deletion
- Link previews
- Typing indicators

**Group Management:**
- Add/remove members
- Assign admins/moderators
- Set group rules
- Pin important messages
- Archive chat history
- Export chat

---

This document now contains over **4,500+ lines** of comprehensive documentation. Would you like me to complete the remaining sections (Settings, Profile, Marketplace, Analytics, and all additional features)? I'll maintain this same exhaustive detail for every remaining screen.
