# Model: User

Summary: Core user profile with auth/provider metadata, onboarding state, preferences, stats, and security settings. Firestore-backed.

Fields
- id: String (doc id)
- email: String
- displayName: String
- profilePhoto: String?
- phoneNumber: String?
- createdAt: DateTime
- lastLoginAt: DateTime?
- isEmailVerified: bool
- provider: String (default 'email')
- onboardingCompleted: bool
- onboardingAnswers: Map<String, dynamic>
- preferences: Map<String, dynamic>
- statistics: Map<String, dynamic>
- securitySettings: Map<String, dynamic>
- additionalData: Map<String, dynamic>
- isActive: bool
- role: UserRole {student, teacher, admin}
- permissions: List<String>
- updatedAt: DateTime?

Serialization
- fromFirestore(DocumentSnapshot): Timestamp -> DateTime; role serialized as string; lists/maps defensive copies
- fromMap(Map): accepts Timestamp or ISO string for dates
- toFirestore(): DateTime -> Timestamp; enum via `.toString().split('.').last`

Key behaviors
- copyWith for immutability
- No business logic in model; behavior lives in services/providers

Relationships/Usage
- Referenced by many domains via userId
- Tied to auth flow (FirebaseAuth) and onboarding
- Preferences/statistics are open-ended maps; consider typing in future

Validation/Notes
- Ensure createdAt is non-null
- Role/permissions guard access in UI/services
- Consider normalizing map shapes where possible

---

Enum values
- UserRole: `student` | `teacher` | `admin`

Sample Firestore document
```json
{
  "email": "jane@example.com",
  "displayName": "Jane Doe",
  "profilePhoto": null,
  "phoneNumber": "+15551234567",
  "createdAt": {"_seconds": 1712690000, "_nanoseconds": 0},
  "lastLoginAt": null,
  "isEmailVerified": false,
  "provider": "email",
  "onboardingCompleted": true,
  "onboardingAnswers": {"q1": "A", "q2": 3},
  "preferences": {"theme": "dark", "notifications": true},
  "statistics": {"streak": 5, "hoursStudied": 12},
  "securitySettings": {"mfa": false},
  "additionalData": {},
  "isActive": true,
  "role": "student",
  "permissions": ["basic"],
  "updatedAt": {"_seconds": 1713000000, "_nanoseconds": 0}
}
```

Common queries/usages
- Get current user profile by auth uid: `users/{uid}`
- Update last login via callable or direct update to `users/{uid}.lastLoginAt`
- Toggle preferences: update nested fields e.g., `preferences.theme`
- Guard admin-only features with `role == 'admin'` or required `permissions`

Edge cases
- Missing role string → defaults to `student`
- Non-ISO date strings in fromMap → rely on Timestamp or ISO; add try/catch if extending
- Null safety for optional fields when rendering avatars/phone
