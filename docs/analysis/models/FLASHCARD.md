# Model: Flashcard

Summary: Spaced-repetition flashcard linked to user/subject/document/deck with SM-2-like scheduling fields and update logic.

Fields
- id, userId, subjectId, documentId, deckId: String
- front, back: String
- hint: String?
- topic: String
- tags: List<String>
- difficulty: int (1-5)
- createdAt: DateTime
- nextReviewDate: DateTime
- reviewCount: int
- easeFactor: double (1.3-2.5 clamp in logic)
- lastRating: CardRating? {again, hard, good, easy}
- interval, repetition: int (SM-2 fields)
- totalReviews, correctReviews, consecutiveCorrect: int
- lastReviewedAt: DateTime?

Serialization
- fromFirestore/fromMap: Timestamps and ISO accepted; enum by string
- toFirestore: DateTime -> Timestamp; enum -> string

Key behaviors
- updateWithRating(CardRating): computes nextReviewDate, easeFactor, increments reviewCount per SM-2-inspired rules
- copyWith for immutability

Relationships/Usage
- Connected to StudySession (flashcards)
- Generated from Document extraction (documentId)
- Subject linkage filters decks by subjectId

Validation/Notes
- Ensure easeFactor stays within bounds (1.3-2.5)
- Be careful with duplicate Flashcard type in flashcard_session.dart (session-scoped schema)
