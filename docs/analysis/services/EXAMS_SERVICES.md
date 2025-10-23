# Exam-related Services

Files:
- `lib/services/exam_service.dart` — minimal local ChangeNotifier for wiring/demo.
- `lib/services/proctored_exam_service.dart` — full proctoring-enabled exam orchestration.
- Integration endpoints used by `ExamProvider` are in `lib/services/integration_service.dart` (getExamById, submitExamAnswers, generateWeeklyExam, lists).

Highlights
- `ProctoredExamService`:
  - Creates exams via `ChatGPTServiceV2.generateWeeklyExam` and persists to Firestore.
  - Proctoring loop using `camera` + `google_mlkit_face_detection`; records suspicious activities and face detections to Firestore.
  - Scoring pipeline `_calculateExamScore` reading stored answers; writes results and status.
- `ExamService` (lightweight): Demo list and question management for compile-time wiring in some screens.

Notes
- Two exam flows coexist: IntegrationService-backed and Firestore/proctored service-backed; document which screens use which.
- For security, ensure camera permissions and consent flows for proctoring.
