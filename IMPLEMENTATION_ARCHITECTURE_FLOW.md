# System Architecture Flow - How Components Work Together

## 🔄 Complete Data Flow Diagram

```
┌─────────────────────────────────────────────────────────────────────────┐
│                          USER ONBOARDING PHASE                          │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                OnboardingScreen (lib/screens/onboarding/onboarding_screen.dart)
                OnboardingController (lib/controllers/onboarding_controller.dart)
                                    │
                        Collects 10 questions' answers
                                    │
                                    ▼
                ClaudeService.chat() - Analyzes responses
                Creates learning profile with:
                - Focus duration, learning style, goals
                - Study preferences, optimal times
                                    │
                                    ▼
                Firestore: users/{userId}/profile
                                    │
                                    ▼
        Navigate to UploadScreen (lib/screens/onboarding/upload_screen.dart)

┌─────────────────────────────────────────────────────────────────────────┐
│                      DOCUMENT UPLOAD & PROCESSING                       │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                User selects 1-9 files via file picker
                                    │
                                    ▼
        For each file:
            DocumentUploadService.processDocument()
                ├─ PDF: PDF.co API extracts text
                ├─ DOCX: CloudConvert → PDF → PDF.co
                └─ TXT: Direct read
                                    │
                                    ▼
            DocumentService.uploadAndProcessDocument()
                ├─ Store raw text in Firestore
                └─ Send to Claude for analysis
                                    │
                                    ▼
            ClaudeService.analyzeDocument()
                ├─ Identify subject/course
                ├─ Extract chapters (regex + AI)
                ├─ Extract topics per chapter
                ├─ Extract subtopics per topic
                ├─ Identify key concepts
                └─ Estimate study time needed
                                    │
                                    ▼
        Firestore: documents/{docId}/ 
            - structure: {chapters, topics, subtopics}
            - metadata: {subject, estimatedHours, concepts}

┌─────────────────────────────────────────────────────────────────────────┐
│                       TIMETABLE GENERATION PHASE                        │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
        User navigates to Timetable screen
        Clicks "AI Generate Timetable"
                                    │
                                    ▼
        AITimetableGenerationScreen shows:
            - List of uploaded documents/courses
            - Checkboxes to select courses
            - Study hours per day slider (1-12)
            - Start date picker
                                    │
                                    ▼
        User clicks "Generate"
                                    │
                                    ▼
        AITimetableService.generateTimetableFromDocuments()
            │
            ├─ Fetch user profile (focus duration, preferences)
            ├─ Fetch all selected documents
            ├─ Calculate total study hours needed
            ├─ Distribute across days based on user's daily limit
            │
            ▼
        ClaudeService.generateStudyPlan()
            - Input: Documents structure, user preferences
            - Output: Optimal course sequence and daily schedule
                                    │
                                    ▼
        Display editable timetable:
            - Calendar view with courses positioned
            - User can drag/drop to change dates
            - User can edit hours per subject
                                    │
                                    ▼
        User clicks "Confirm"
                                    │
                                    ▼
        For each course in timetable:
            Generate detailed study materials
                                    │
                                    ▼
            AITimetableService._generateDailyLessons()
                │
                ├─ For each topic in course:
                │   ├─ Break into subtopics
                │   └─ For each subtopic:
                │       │
                │       ▼
                │   ClaudeService.generateDailyLesson()
                │       ├─ Create lesson content
                │       ├─ Generate key points
                │       ├─ Create examples
                │       ├─ Determine if image needed
                │       └─ Generate 2-3 questions
                │       │
                │       ▼
                │   IF image needed:
                │       GeminiService.generateImage()
                │           - Use Imagen 3
                │           - Save to Firebase Storage
                │           - Get download URL
                │       │
                │       ▼
                │   Save to Firestore:
                │       study_materials/{userId}/courses/{courseId}/lessons/{lessonId}
                │           - title, chapter, topic, subtopic
                │           - content, keyPoints, examples
                │           - imageUrl (if any)
                │           - questions: [{question, type, options, answer}]
                │           - scheduledDate: from timetable
                │           - completed: false
                │           - spacedRepetitionData: initial state

┌─────────────────────────────────────────────────────────────────────────┐
│                         DAILY STUDY SESSION FLOW                        │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
        Firebase Cloud Functions (scheduled):
            - Runs hourly
            - Checks timetable for upcoming sessions
            - Sends notifications X minutes before
                                    │
                                    ▼
        User receives notification: "Biology starts in 10 minutes"
                                    │
                                    ▼
        User opens app → Study tab
                                    │
                                    ▼
        StudyScreen (lib/screens/study/study_screen.dart)
            - Shows today's scheduled courses
            - User clicks "Start Study"
                                    │
                                    ▼
        FlashcardSessionScreen loads:
            Query Firestore:
                study_materials/{userId}/courses/{courseId}/lessons
                WHERE scheduledDate == today
                WHERE completed == false
                ORDER BY lessonId
                                    │
                                    ▼
            For each lesson:
                │
                ├─ Display flashcard FRONT:
                │   ├─ Glassmorphism card with gradient
                │   ├─ Show: title, content, key points
                │   ├─ Show image if imageUrl exists
                │   └─ Smooth animations
                │
                ├─ User reads, taps to flip
                │
                ├─ Display flashcard BACK:
                │   ├─ Show 2-3 questions
                │   ├─ Render based on type:
                │   │   - Multiple choice: Radio buttons
                │   │   - Fill-in-blank: Text input
                │   │   - Essay: Multiline text
                │   └─ User answers
                │
                ├─ AI evaluates answer:
                │   │
                │   ▼
                │   ClaudeService.evaluateAnswer()
                │       - Compare to correct answer
                │       - Assign quality score (0-5)
                │       - Generate feedback
                │   │
                │   ▼
                │   Update spaced repetition:
                │       SpacedRepetitionData.updateOnReview(quality)
                │           - Adjust ease factor
                │           - Calculate next review date
                │           - Update streak
                │   │
                │   ▼
                │   IF quality < 3 (weak answer):
                │       Save to retention/weak_spots:
                │           - topic, subtopic, quality
                │           - source: "lesson"
                │           - spacedRepetitionData
                │
                ├─ Save session data:
                │   study_sessions/{userId}/{sessionId}
                │       - answersGiven: [{ lessonId, quality, isCorrect }]
                │       - weakSpotsIdentified: []
                │
                └─ Load next flashcard
                                    │
                                    ▼
        After focus duration (e.g., 60 minutes):
            - Mark session complete
            - Calculate XP earned
            - Show session summary
            - Trigger 15-minute break notification
                                    │
                                    ▼
        After 15-minute break:
            - Notification: "Next course ready"
            - Repeat flow for next course

┌─────────────────────────────────────────────────────────────────────────┐
│                        WEEKLY EXAM GENERATION                           │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
        Firebase Cloud Function (weekly trigger):
            - Runs every 7 days (Sunday midnight)
            - Queries all study_sessions for past week
            - Identifies all topics covered
                                    │
                                    ▼
            ExamGenerationService.generateWeeklyExam()
                │
                ├─ Fetch all lessons completed this week
                ├─ Group by subject
                ├─ Calculate average study time per subject
                │
                ▼
            For each subject:
                ClaudeService.generateExamQuestions()
                    - Input: All topics covered
                    - Generate questions:
                        - 40% multiple choice
                        - 30% essay
                        - 30% fill-in-blank
                    - Ensure coverage of all topics
                    - Vary difficulty levels
                │
                ▼
            Save to Firestore:
                exams/{userId}/{examId}
                    - subjects: [list]
                    - duration: sum of average times
                    - questions: [array]
                    - scheduledAt: next Monday
                    - status: "pending"
                │
                ▼
            Send notification: "Weekly exam ready!"

┌─────────────────────────────────────────────────────────────────────────┐
│                      PROCTORED EXAM EXECUTION                           │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
        User clicks "Start Exam" in Exams tab
                                    │
                                    ▼
        ProctoredExamScreen (lib/screens/exams/proctored_exam_screen.dart)
            │
            ├─ Initialize camera:
            │   - Request camera permission
            │   - Start camera preview (small circle)
            │   - Initialize face detection
            │
            ├─ Initialize audio monitoring:
            │   - Start microphone (background)
            │   - Monitor for speech/whispers
            │
            ├─ Add app lifecycle observer:
            │   - Detect app minimization
            │   - Detect screen switches
            │
            ├─ Start exam timer (e.g., 180 minutes)
            │
            └─ Display questions as flashcards:
                │
                ├─ For each question:
                │   ├─ Show question text
                │   ├─ Show answer input (based on type)
                │   ├─ Monitor continuously:
                │   │   │
                │   │   ├─ Face detection:
                │   │   │   - IF no face detected for 5 seconds
                │   │   │   - OR multiple faces detected
                │   │   │   → Record suspicious activity
                │   │   │
                │   │   ├─ Audio monitoring:
                │   │   │   - IF speech/whisper detected
                │   │   │   → Record suspicious activity
                │   │   │
                │   │   └─ Screen monitoring:
                │   │       - IF app minimized/backgrounded
                │   │       → Record suspicious activity
                │   │
                │   └─ IF suspicious activities >= 3:
                │       │
                │       ├─ Cancel exam immediately
                │       ├─ Reduce user XP by 50%
                │       ├─ Save attempt with cheatingDetected: true
                │       │
                │       ▼
                │       ClaudeService.generateExamQuestions()
                │           - Generate NEW questions
                │           - Same topics, different wording
                │           - Save as new exam
                │       │
                │       ▼
                │       Show message: "Exam restarted due to suspicious activity"
                │       Restart exam with new questions
                │
                └─ User completes all questions
                                    │
                                    ▼
            Submit exam:
                Save to exam_attempts:
                    - examId, answers, cheatingDetected
                    - startTime, endTime
                                    │
                                    ▼
            Show: "Exam submitted. Results in 15 minutes."
            Start 15-minute break timer

┌─────────────────────────────────────────────────────────────────────────┐
│                        AUTO-GRADING SYSTEM                              │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
        Firebase Cloud Function (triggered on exam submission):
            Wait 15 minutes (break period)
                                    │
                                    ▼
            ExamGradingService.gradeExam()
                │
                ├─ Grade multiple choice:
                │   - Direct comparison
                │   - Instant scoring
                │
                ├─ Grade fill-in-blank:
                │   - Fuzzy string matching
                │   - Accept synonyms
                │   - Case-insensitive
                │
                ├─ Grade essays:
                │   │
                │   ▼
                │   For each essay question:
                │       ClaudeService.gradeEssay()
                │           - Input: Question, model answer, student answer
                │           - Check key concepts mentioned
                │           - Evaluate argument structure
                │           - Assess accuracy
                │           - Assign partial credit
                │           - Generate detailed feedback
                │
                ├─ Calculate scores:
                │   - Total score
                │   - Per-subject scores
                │   - Identify weaknesses
                │
                ├─ Generate recommendations:
                │   ClaudeService.generateStudyRecommendations()
                │       - Based on incorrect answers
                │       - Suggest review topics
                │
                └─ Save results:
                    exam_results/{userId}/{resultId}
                        - totalScore, subjectScores
                        - weaknesses: [topics]
                        - recommendations: [text]
                                    │
                                    ▼
        Wait until end of day (11:59 PM)
                                    │
                                    ▼
        Send all results together:
            - Generate PDF report
            - Upload to Firebase Storage
            - Save download URL
            - Send notification: "Your exam results are ready"

┌─────────────────────────────────────────────────────────────────────────┐
│                     RETENTION/REVIEW SYSTEM                             │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
        User clicks "Review" tab (NEW navigation button)
                                    │
                                    ▼
        ReviewScreen shows 3 sections:
            │
            ├─ 1. WEEKLY REVIEW NOTES
            │   │
            │   ├─ Firebase Cloud Function (weekly):
            │   │   - Runs every Sunday
            │   │   - Collects all topics from past week
            │   │   │
            │   │   ▼
            │   │   ClaudeService.generateWeeklySummary()
            │   │       - Condense all lessons
            │   │       - Create summary flashcards
            │   │       - Highlight key concepts
            │   │   │
            │   │   ▼
            │   │   Save to: retention/{userId}/weekly_reviews/{weekId}
            │   │
            │   └─ Display as flashcards:
            │       - Front: Topic summary
            │       - Back: Key points quiz
            │
            ├─ 2. EXAM FAILED SECTIONS
            │   │
            │   ├─ Query exam_results:
            │   │   - Find all incorrect answers
            │   │   - Group by topic
            │   │
            │   └─ For each failed question:
            │       │
            │       ├─ Create review flashcard:
            │       │   - Front: Original question
            │       │   - Back: Correct answer + explanation
            │       │
            │       └─ Link to related lessons
            │
            └─ 3. WEAK SPOTS (AI-DETECTED)
                │
                ├─ Query retention/weak_spots:
                │   WHERE masteryLevel < 0.7
                │   ORDER BY spacedRepetitionData.nextReview
                │
                ├─ Filter due for review (spaced repetition)
                │
                └─ Display as flashcards:
                    │
                    ├─ Front: Weak topic content
                    │   - Simplified explanation
                    │   - AI generates "light" content
                    │   - Never goes too deep
                    │
                    ├─ Back: Practice question
                    │   - Single question
                    │   - Gradually increases difficulty
                    │
                    ├─ User answers
                    │
                    ├─ AI evaluates (quality 0-5)
                    │
                    ├─ Update spaced repetition:
                    │   - IF quality >= 4:
                    │       - Increase masteryLevel
                    │       - Longer interval for next review
                    │   - ELSE:
                    │       - Keep reviewing frequently
                    │
                    └─ IF masteryLevel >= 0.9:
                        - Remove from weak spots
                        - Mark as mastered

┌─────────────────────────────────────────────────────────────────────────┐
│                    AI KNOWLEDGE GRAPH SYSTEM                            │
└─────────────────────────────────────────────────────────────────────────┘

Every AI operation includes verification:

ClaudeService wrapper methods:
    │
    ├─ generateLesson():
    │   ├─ Generate content
    │   ├─ Verify against source document
    │   ├─ Check for contradictions
    │   └─ Flag if uncertain
    │
    ├─ generateExamQuestion():
    │   ├─ Generate question
    │   ├─ Verify topic was actually taught
    │   ├─ Ensure answer exists in materials
    │   └─ Cross-check with document
    │
    ├─ gradeEssay():
    │   ├─ Grade answer
    │   ├─ Compare to model answer
    │   ├─ Check factual accuracy
    │   └─ Never accept false information
    │
    └─ Knowledge Graph Storage:
        knowledge_graph/{userId}/
            - concepts: [{name, definition, sourceDocId}]
            - relationships: [{concept1, concept2, type}]
            - verified_facts: [array]
        
        All AI responses checked against this graph.
        No hallucinations allowed.

┌─────────────────────────────────────────────────────────────────────────┐
│                      NOTIFICATION SYSTEM                                │
└─────────────────────────────────────────────────────────────────────────┘

Firebase Cloud Messaging + Local Notifications:

Types:
    │
    ├─ Study Reminders:
    │   - Triggered X minutes before scheduled session
    │   - Customizable timing (user preference)
    │   - Shows course name and duration
    │
    ├─ Break Notifications:
    │   - Triggered after study session ends
    │   - "Take a 15-minute break!"
    │   - Countdown timer shown
    │
    ├─ Exam Notifications:
    │   - Weekly exam ready: Sunday night
    │   - Exam day reminder: Monday morning
    │   - Results ready: End of exam day
    │
    ├─ Achievement Notifications:
    │   - XP milestones reached
    │   - Study streak maintained
    │   - Weak spot mastered
    │
    └─ Review Reminders:
        - Weekly review available
        - Spaced repetition due
        - Failed exam sections ready

Implementation:
    NotificationService:
        - Schedule local notifications
        - Handle FCM push notifications
        - Update notification badge
        - Deep link to relevant screen

┌─────────────────────────────────────────────────────────────────────────┐
│                          DATA SYNC FLOW                                 │
└─────────────────────────────────────────────────────────────────────────┘

All data flows through Firestore in real-time:

    User Action → Service → Firestore → UI Updates
                     ↓
                 Claude/Gemini AI (if needed)
                     ↓
                 Firestore Save
                     ↓
                 StreamBuilder updates UI

No mock data. No hardcoded data. All real-time.

---

**CRITICAL INTEGRATION POINTS**:

1. OnboardingController → ClaudeService → Firestore profile
2. UploadScreen → DocumentUploadService → ClaudeService → Firestore documents
3. AITimetableService → ClaudeService/GeminiService → Firestore study_materials
4. StudyScreen → SpacedRepetition → Firestore sessions
5. ProctoredExamScreen → Anti-cheat monitoring → ExamGradingService
6. ReviewScreen → SpacedRepetition → Firestore weak_spots

All connected. All enterprise-grade. All production-ready.
