# ER Map (Skeleton)

High-level relationships among core entities.

- User (id)
  - 1..* Subject (userId)
    - 1..* Document (subjectId, userId)
      - 0..* Flashcard (documentId, subjectId, userId)
    - 1..* StudyMaterial (subject, userId)
      - 0..* QuestionPool (materialId)
      - 0..* StudySession (materialId, userId) // session variant inside study_material.dart
    - 0..* StudySession (subjectId, userId) // general session model in study_session.dart
    - 0..* LearningAnalytics (subject, userId)
  - 0..* UserSession (userId)
  - 0..* VoiceNote (userId)
  - 0..* Group/Message/Friend (social domains)
  - 1..1 StudentProfile (userId)
  - 0..* Course (userId)
    - 1..* Chapter (courseId)
      - 1..* Unit (chapterId)
        - 1..* Topic (unitId)
  - 0..* StudyPlan (userId)
    - (proposed) 1..* ScheduleEntry (planId)

Other key domains:
- EnhancedBattle
  - participants[*] -> User (by userId)
  - questions[*] <- QuestionPool (by subject/material alignment)
  - results -> ParticipantResult (per user)
  - subject (string) aligns with Subject.name
- Exam / ExamQuestion
  - Note duplicate ExamQuestion models; unify or namespace during service docs

New relationships
- User 1:1 StudentProfile (User.id → StudentProfile.userId)
- User 1:N Course (User.id → Course.userId)
- Course 1:N Chapter → 1:N Unit → 1:N Topic
- Course N:1 StudyMaterial (source linkage via `sourceFile` or mapping table)
- StudySession N:1 Course (via subjectId/courseId)
- Exam N:1 Course (subject/course linkage); ExamQuestion N:1 Exam
- ProctoringAnalysis N:1 Exam (as embedded arrays/fields)
- User 1:N StudyPlan (User.id → StudyPlan.userId)
- StudyPlan N:M Subject (by name currently; recommend Subject.id linkage)
- StudyPlan 1:N ScheduleEntry (planned)

Notes
- Enums serialized via string across Firestore
- Timestamps stored as Firestore Timestamp; models accept Timestamp or ISO string on read
- Some legacy/temporary models exist (gamification_temp, social_learning_temp, guild, skill_tree)
