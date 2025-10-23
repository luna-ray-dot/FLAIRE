# Authentication Flow

Screens
- Login (`lib/screens/auth/login_screen.dart`)
  - Inputs: email, password
  - Validations: email regex; password length >= 6
  - Actions: signIn -> on success navigate to dashboard; Google sign-in supported; forgot password link; link to Sign Up
- Signup (`lib/screens/auth/signup_screen.dart`)
  - Inputs: name, email, password, confirm
  - Validations: email regex; strong password (upper/lower/number); confirm match; accept terms
  - Actions: signUp -> on success navigate to onboarding; Google sign-up supported; back to Login link
- Forgot Password (`lib/screens/auth/forgot_password_screen.dart`)
  - Inputs: email; validation like Login
  - Action: sendPasswordResetEmail -> success state shows confirmation; link back to Login
- Onboarding (`lib/screens/onboarding/onboarding_screen.dart`)
  - 20-question assessment; stores answers; requires AuthProvider.user
  - Submits via IntegrationService.completeOnboarding(userId, answers)
  - On success: reloads user via UserProvider; navigate to dashboard
- Upload (Onboarding step) (`lib/screens/onboarding/upload_screen.dart`)
  - Upload files, choose subject, process via DocumentService + ChatGPTService
  - On success or skip: proceed to Dashboard

State & Services
- Provider: AuthProvider (Auth state), UserProvider (profile), GradientThemeProvider (UI)
- Services: AuthService, IntegrationService (onboarding), DocumentService (uploads), ChatGPTService

Flow Summary
1) New user → Signup → Onboarding → Upload (optional) → Dashboard
2) Existing user → Login → Dashboard
3) Forgot password → Email link → Back to Login

Security & Session
- Firebase Auth manages session; AuthProvider listens to `authStateChanges`
- Firestore user doc updated via AuthService

Navigation
- Uses `AppRouter` named routes: loginRoute, signupRoute, forgotPasswordRoute, onboardingRoute, dashboardRoute
