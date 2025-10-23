# Model: Subject

Summary: A user-owned subject grouping documents, materials, and cards with a mastery score used across UI and analytics.

Fields
- id, userId: String
- name: String
- color: String (hex)
- createdAt: DateTime
- documentCount: int
- totalCards: int
- masteryLevel: double (0-100)

Serialization
- fromFirestore/fromMap: supports Timestamp or ISO; numeric coercion for mastery
- toFirestore: DateTime -> Timestamp

Relationships/Usage
- Parent for `Document`, `StudyMaterial`, and `Flashcard` (via subjectId/subject string)
- Used to aggregate counts and display subject chips/colors

Validation/Notes
- Ensure color string is valid hex
- Mastery computation likely updated by analytics/services
