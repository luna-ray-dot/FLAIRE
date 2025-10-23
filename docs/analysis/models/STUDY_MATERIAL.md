# Model: StudyMaterial (+ Stats, QuestionPool)

Summary: Uploaded/curated learning material with metadata, progress, and generated question pools used for reviews and battles.

Fields (StudyMaterial)
- id, userId: String
- name, fileName, fileUrl, fileType: String
- fileSize: int (bytes), pageCount: int
- subject: String; chapter/topic: String?
- description: String?
- isCovered: bool; coveredAt: DateTime?
- studyNotes: String?
- uploadedAt, updatedAt: DateTime
- metadata: Map<String, dynamic>?
- stats: StudyMaterialStats

Fields (StudyMaterialStats)
- totalQuestions, usedQuestions, availableQuestions, timesUsed, reviewCount: int
- lastUsedAt, lastReviewedAt: DateTime?
- averageScore: double
- difficultyBreakdown: Map<String, int>
- analytics: Map<String, dynamic>?

Fields (QuestionPool)
- id, materialId: String
- question: String; options: List<String>
- correctAnswer, explanation: String
- difficulty, subject: String
- timeLimit, points: int
- hint: String?
- timesUsed: int; lastUsedAt: DateTime?
- usedInBattles: List<String>
- createdAt: DateTime
- metadata: Map<String, dynamic>?

Serialization
- Robust Timestamp handling to/from Map across all three types
- Enum usage: StudySessionType (for session variant in this file) via .name

Key behaviors
- Convenience getters: fileSizeDisplay, displayName, canUseInBattle, coverageStatus, lastUsedDisplay
- Stats getters: usagePercentage, hasUnusedQuestions, isExhausted, usageStatus
- QuestionPool getters: isUnused, isRecentlyUsed, usageStatus

Relationships/Usage
- Materials belong to a subject; feed `QuestionPool` used in battles/quizzes
- Ties into session model variant (practice/review/battle/quiz) for material-level sessions

Validation/Notes
- Ensure fileUrl security and storage rules
- Keep subject references consistent (string vs subjectId across models)
