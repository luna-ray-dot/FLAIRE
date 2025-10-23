# Model: StudySession

Summary: Tracks a user's study activity session with metrics, status, difficulty, and computed quality metrics.

Fields
- id, userId, subjectId: String
- type: StudySessionType {flashcards, quiz, reading, practice, review}
- topicIds: List<String>
- startTime: DateTime; endTime: DateTime?
- duration: int (minutes)
- targetDuration: int (minutes)
- customGoal: String?
- status: StudySessionStatus {active, paused, completed, abandoned}
- cardsStudied, cardsCorrect, cardsIncorrect: int
- xpEarned, streakBonus: int
- focusScore: double (0.0-1.0)
- difficulty: StudyDifficulty {easy, medium, hard, expert}
- createdAt, updatedAt: DateTime

Serialization
- fromFirestore/fromMap: robust date parsing (Timestamp or ISO)
- toFirestore: DateTime -> Timestamp; enum -> string

Key behaviors
- Computed getters: accuracy, totalXP, flags (isActive, isCompleted), actualDuration, isOverTarget, progressPercentage
- qualityScore (0-100) weighted by accuracy, focus, duration, consistency; performanceRating string
- copyWith for updates

Relationships/Usage
- Consumes flashcards/quiz data during a session
- Drives gamification (xpEarned, streakBonus)

Validation/Notes
- Ensure startTime <= endTime when completed
- Duration vs actualDuration discrepancy may exist; clarify source of duration value
