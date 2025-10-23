# Service: AuthService

Purpose: Wraps FirebaseAuth/Firestore and Google Sign-In; creates/reads/updates user profiles; exposes Result<T> for operations.

Capabilities
- signUpWithEmailAndPassword(email, password, displayName) -> Result<FirebaseUser>
- signInWithEmailAndPassword(email, password) -> Result<FirebaseUser>
- signOut(), sendPasswordResetEmail(email)
- authStateChanges stream; currentUser getter
- getUserData(uid) -> Result<User>
- updateUserData(uid, Map)
- Google auth: signInWithGoogle(), signOutFromGoogle(), isSignedInWithGoogle(), getGoogleUser(), linkGoogleAccount(), unlinkGoogleAccount(), isLinkedToGoogle(), getLinkedProviders()
- updateUserProfile(userId, displayName, profileImageUrl?)
- updateLearningProfile(userId, learningStyle, difficulty, subjects, goals)

Dependencies
- FirebaseAuth, FirebaseFirestore, GoogleSignIn, FirebaseFunctions
- Models: User
- Core: GlobalErrorHandler, Validators, Result

Notes
- Creates Firestore user doc aligned to models/user.dart via toFirestore()
- Calls callable function updateUserLastLogin on sign-in/up
- Surfaces FirebaseAuthException as user-friendly messages
