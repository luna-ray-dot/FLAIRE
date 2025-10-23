# Auth Flow Diagram (Textual)

- Start
  - [Unauthenticated] → Login
    - Sign In (email/password) → AuthService.signIn → [Success] → Dashboard
    - Google Sign-In → AuthService.signInWithGoogle → [Success] → Dashboard
    - Forgot Password → ForgotPassword → sendPasswordResetEmail → Email sent → Back to Login
    - Go to Signup → Signup
  - Signup
    - Create Account → AuthService.signUp → [Success] → Onboarding
    - Google Signup → AuthService.signInWithGoogle → [Success] → Onboarding
  - Onboarding
    - Answer 20 questions → IntegrationService.completeOnboarding → [Success] → Dashboard
    - Optional Upload → DocumentService.uploadAndProcessDocument → Proceed
- End

Notes: AuthProvider holds user; UserProvider refreshes after onboarding; navigation via AppRouter.
