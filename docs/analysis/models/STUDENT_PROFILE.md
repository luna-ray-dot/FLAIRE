# Model: StudentProfile

File: `lib/models/student_profile.dart`

Summary
- Per-user learning preferences and study plan parameters captured during onboarding and adjusted over time.

Fields
- id: String (doc id)
- userId: String (FK → users/{uid})
- learningStyle: String (e.g., visual/auditory/kinesthetic)
- learningSpeed: String (slow/medium/fast)
- studyGoal: String (e.g., improve_grades, pass_exam)
- availableHours: Map<String, int> (day-of-week → hours)
- preferredStudyTime: String (morning/afternoon/evening)
- sessionDuration: int (minutes)
- breakDuration: int (minutes)
- weakestSubjects: List<String>
- strengths: List<String>
- motivationType: String (achievement/avoidance/etc.)
- difficultyPreference: String (moderate/etc.)
- studyHabits: Map<String, bool>
- createdAt: DateTime
- updatedAt: DateTime

Serialization
- fromFirestore(DocumentSnapshot): Timestamp → DateTime
- toFirestore(): DateTime → Timestamp

Relationships/Usage
- User 1:1 StudentProfile via `userId`.
- Used by `IntegrationService.completeOnboarding` to tailor schedules/exams.
- Surfaces in Study/Analytics personalization (durations, difficulty, reminders).

Edge cases
- Ensure availability maps and habits have defaults to avoid null checks.
- Session/break durations should be bounded (e.g., 15–90 mins; 5–20 mins).
