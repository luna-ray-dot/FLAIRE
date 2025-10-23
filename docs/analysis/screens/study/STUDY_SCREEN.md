# Study Screen

File: `lib/screens/study/study_screen.dart`

Purpose
- Entry point to start AI-assisted study sessions, select subjects from uploaded courses, and review recent sessions.

Key dependencies
- Providers: `StudyProvider`, `DocumentProvider`, `GradientThemeProvider`.
- Widgets: `SubjectSelectionCard`, `StudySessionCard`, `RecentSessionsList`, `LoadingButton`.

Data loading
- On init, loads recent sessions and courses in parallel.
- Pull-to-refresh via AppBar refresh icon.

Interactions
- Quick Start: opens subject selection dialog. On selection → `startStudySession` then routes to `/study/session` with `{sessionId, subject, topic}`.
- Subject grid: taps start a session for that course.
- Recent sessions: links to analytics route for details.

Edge cases
- No courses → CTA to upload document.
- Start session failure → snackbar error.
