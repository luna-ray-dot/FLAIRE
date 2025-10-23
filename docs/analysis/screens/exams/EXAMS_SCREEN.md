# Exams Screen

File: `lib/screens/exams/exams_screen.dart`

Purpose
- Hub for practice generation, upcoming schedule, and history.

Key dependencies
- Providers: `ExamProvider`, `DocumentProvider`, `GradientThemeProvider`.
- Widgets: `ExamCard`, `UpcomingExamsList`, `ExamHistoryList`, `LoadingButton`.

Data loading
- On init: loads upcoming, history, and courses.
- Tabs: Practice, Upcoming, History.

Interactions
- Practice: `Generate Practice Exam` button → `_generatePracticeExam()` (calls provider; not shown in snippet but expected to generate and navigate).
- Subject exams: tap card → `_startSubjectExam(course.id, course.title)` → navigates to `/exams/taking`.
- Upcoming: tap item → navigate to `/exams/taking` with `{ examId, examTitle }`.
- History: tap item → navigate to `/exams/results` with `{ examId, score, totalQuestions }`.

Edge cases
- Loading skeletons when fetching.
- No courses → CTA card.
- No upcoming/history → dedicated empty states.
