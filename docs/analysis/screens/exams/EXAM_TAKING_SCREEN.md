# Exam Taking Screen

File: `lib/screens/exams/exam_taking_screen.dart`

Purpose
- Runs an exam session with timer and deck UI; collects answers and submits for scoring.

Inputs
- `examId: String`, `examTitle: String`

Behavior
- On init: `ExamProvider.startExam(examId)` → sets `currentExam` and starts countdown.
- Displays questions via `UniversalFlashcardDeck` (exam mode: no flip/explanations, manual navigation, per-question duration).
- Collects `_answers` keyed by question id.
- On completion/timeout: `submitExamAnswers` then route to `/exams/results` with score + totals.

Edge cases
- Loading spinner; no exam/questions states with back button.
- Exit dialog warns loss of progress.
