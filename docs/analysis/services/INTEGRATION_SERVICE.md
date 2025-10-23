# Service: IntegrationService

Purpose: Orchestrates AI services and database operations for end-to-end flows (onboarding, document processing, sessions, exams).

Key methods (excerpt)
- completeOnboarding(userId, answers) -> Result<StudentProfile>
- processDocument(userId, filePath, fileName) -> Result<Course>
- startFlashcardSession(userId, subject, topic, sourceMaterial) -> Result<FlashcardSession>
- completeFlashcardSession(sessionId, answers) -> Result<Map>
- startExam(userId, subject, topicsCovered) -> Result<Exam>
- completeExam(examId, studentAnswers) -> Result<Map>

Dependencies
- ChatGPTServiceV2, DatabaseService, PDFProcessingService, AIRouter (optional)
- Models: StudentProfile, Course, FlashcardSession, Exam, FailedQuestion
- Core: Result, GlobalErrorHandler

Notes
- Bridges AI outputs with persistence layer
- Builds performance history and pending reviews from DB data
