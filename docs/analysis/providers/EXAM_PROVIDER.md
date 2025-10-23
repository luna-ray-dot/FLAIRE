# ExamProvider

File: `lib/providers/exam_provider.dart`

Purpose
- Manages practice/upcoming exams, exam history, and active exam lifecycle. Bridges UI to `IntegrationService` for fetching/exam submission.

State
- `upcomingExams: List<Map<String, dynamic>>`
- `examHistory: List<Map<String, dynamic>>`
- `currentExam: Map<String, dynamic>?`
- `isLoading: bool`, `error: String?`
- `currentUserId: String?` (setter)

Key methods
- `loadUpcomingExams()`, `loadExamHistory()` — fetch lists via IntegrationService.
- `startExam(examId)` — sets `currentExam` from `getExamById`.
- `submitExamAnswers(examId, answers)` — submits payload `{answers: List<{questionId, answer}>}`; refreshes exam history.
- `generateWeeklyExam()` — requests weekly exam and refreshes upcoming.
- Firestore utilities: `createExam`, `loadUserExams`, `deleteExam`, `submitExam` (legacy Firestore flow maintained alongside IntegrationService usage).

Consumers
- `ExamsScreen`, `ExamTakingScreen`, `ExamResultsScreen`.

Notes
- `userExams` getter currently returns `_upcomingExams` (likely a bug); consider returning `_userExams`.
- Consider typed models instead of dynamic Maps to reduce runtime errors.
