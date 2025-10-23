# StudyProvider

File: `lib/providers/study_provider.dart`

Purpose
- Orchestrates study flows via `IntegrationService`: start/complete study sessions, manage ratings, and expose recent sessions and current flashcards to UI.

State
- `recentSessions: List<Map<String, dynamic>>` — recent session summaries from backend.
- `currentFlashcards: List<Flashcard>` — active deck for a session.
- `isLoading: bool`, `error: String?` — request status.
- `subjects: List<String>` — static subject list used in some UIs.

Key methods
- `loadRecentSessions()` → fetches sessions (Result<List<Map>>).
- `startStudySession({ userId, subjectId, type })` → Result<Map> with session info (id, etc.).
- `submitFlashcardRating({ flashcardId, rating })` → persists a card rating.
- `completeStudySession({ sessionId, ratings })` → completes session and refreshes recent sessions.
- `createFlashcard({ front, back, topic, subject, tags })` → creates a new flashcard via integration.

Dependencies
- `IntegrationService` — single injected dependency to reach backend/AI orchestrations.

Consumers
- `StudyScreen`, `FlashcardSessionScreen`, recent-session widgets.

Notes
- `userId` in `startStudySession` should be sourced from `AuthProvider.user?.id` in callers; enforce non-empty.
- Consider type-safe models for recent sessions to avoid dynamic Map usage.
