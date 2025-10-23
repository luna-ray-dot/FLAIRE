# Provider: AuthProvider

Purpose: Manages authentication state and user profile caching. Bridges UI ↔ AuthService (Firebase Auth + Firestore user doc).

State
- user: User? (current user profile)
- isLoading: bool
- isAuthenticated: bool computed

Public methods
- initialize()/checkAuthStatus(): bootstraps and refreshes auth state
- signUp(email, password, displayName) -> String? error
- signIn(email, password) -> String? error
- signOut()
- sendPasswordResetEmail(email) -> String? error
- refreshUser()
- Google: signInWithGoogle(), signOutFromGoogle(), isSignedInWithGoogle(), linkGoogleAccount(), unlinkGoogleAccount(), isLinkedToGoogle(), getLinkedProviders()
- updateProfile(displayName, profileImageUrl?)
- updateLearningProfile(learningStyle, difficulty, subjects, goals)
- updateAppearancePreferences({...})
- deactivateAccount(), deleteAccount()

Dependencies
- AuthService: email/password auth, Google auth, Firestore read/write, server callable (updateUserLastLogin)
- FirebaseAuth stream: authStateChanges
- Firestore: users collection

Error handling
- Returns String? error messages for UI snackbars
- Uses GlobalErrorHandler inside AuthService

UI consumers
- Login/Signup/ForgotPassword/Onboarding flow
- Settings/Profile screens
