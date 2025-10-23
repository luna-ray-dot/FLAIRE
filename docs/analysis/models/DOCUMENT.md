# Model: Document

Summary: Uploaded learning document with processing pipeline state and AI extraction outputs.

Fields
- id, userId, subjectId: String
- fileName, fileUrl: String
- fileSize: int (bytes)
- uploadedAt: DateTime
- processingStatus: ProcessingStatus {pending, processing, completed, failed}
- totalPages: int
- extractedTopics: List<String>
- generatedCardCount: int
- aiAnalysis: Map<String, dynamic>?
- updatedAt: DateTime?

Serialization
- fromFirestore/fromMap: Timestamp or ISO date support; enum by string
- toFirestore: DateTime -> Timestamp; enum -> string

Key behaviors
- copyWith for immutability

Relationships/Usage
- Source for Flashcard generation (documentId links)
- Appears in subject document lists and analytics

Validation/Notes
- Ensure fileUrl security rules in Firestore/Storage align
- processingStatus transitions should be enforced by services
