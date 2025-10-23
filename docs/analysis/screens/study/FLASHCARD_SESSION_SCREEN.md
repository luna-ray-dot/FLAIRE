# Flashcard Session Screen

File: `lib/screens/study/flashcard_session_screen.dart`

Purpose
- Runs a study session using a universal flashcard deck component; collects per-card ratings and completes the session.

Inputs (via route args)
- `sessionId: String`
- `subject: String`
- `topic: String`

Behavior
- Builds `UniversalFlashcardDeck` from `StudyProvider.currentFlashcards`.
- On answer: maps to rating {again, hard, good, easy} and stores by flashcardId.
- On deck complete: validates all cards rated, calls `completeStudySession`, shows result snackbar, and returns to previous screen.

UI
- Gradient background, glass AppBar with close/help actions.
- No-cards state with go-back button.

Notes
- Ensure `StudyProvider.currentFlashcards` is pre-populated by the flow that starts the session (via IntegrationService).
- Consider adding loading/error display for initial deck fetch if not present.
