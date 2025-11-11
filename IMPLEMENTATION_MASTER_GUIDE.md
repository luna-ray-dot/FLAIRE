# FLAIRE Learning System - Complete Implementation Guide

## 🎯 System Overview

This is the MASTER GUIDE for implementing a comprehensive AI-powered adaptive learning system with these key features:

### Core Learning Flow
1. **Onboarding** → User answers questions, AI learns preferences
2. **Document Upload** → 1-9 documents, AI extracts content
3. **Timetable Generation** → AI creates personalized schedule
4. **Study Sessions** → Flashcard-based learning with questions
5. **Weekly Exams** → Auto-generated tests with anti-cheating
6. **Review/Retention** → Targeted revision of weak areas

## 📁 Existing Files Analysis

### ✅ Already Implemented (DO NOT CREATE NEW)
```
Onboarding:
- lib/screens/onboarding/onboarding_screen.dart (EMPTY - needs implementation)
- lib/controllers/onboarding_controller.dart (EMPTY - needs implementation)
- lib/screens/onboarding/upload_screen.dart (EXISTS - has file upload UI)

Document Processing:
- lib/services/document_upload_service.dart (EXISTS - has PDF.co/CloudConvert)
- lib/services/document_service.dart (EXISTS - has AI extraction)

Timetable:
- lib/services/ai_timetable_service.dart (EXISTS - generates from exams)
- lib/screens/timetable/ai_timetable_generation_screen.dart (EXISTS)
- lib/screens/timetable/timetable_screen.dart (EXISTS)

Study System:
- lib/screens/study/study_screen.dart (EXISTS - basic layout)
- lib/widgets/study/flashcard_widget.dart (EXISTS)
- lib/models/flashcards/spaced_repetition.dart (EXISTS - SM-2 algorithm)

Exams:
- lib/screens/exams/proctored_exam_screen.dart (EXISTS - has camera/monitoring)
- lib/screens/exams/exam_taking_screen.dart (EXISTS)
- lib/screens/exams/exam_results_screen.dart (EXISTS)

AI Services:
- lib/services/ai/claude_service.dart (EXISTS - primary AI)
- lib/services/gemini_service.dart (EXISTS - Imagen 3 for images)
- lib/core/services/service_registry.dart (EXISTS)
```

## 🔄 Complete User Journey

### Phase 1: Onboarding (User Profile Creation)
```
User opens app → Onboarding screen → Answers questions:
1. What subjects are you studying?
2. How many hours can you study without interruption?
3. What's your preferred learning style? (Visual/Auditory/Reading/Kinesthetic)
4. What time of day do you focus best?
5. Do you prefer short bursts or long sessions?
6. What's your current academic level?
7. Any learning disabilities or special needs?
8. What are your learning goals?
9. How do you prefer to take breaks?
10. What motivates you to study?

→ Answers sent to Claude AI
→ AI creates user learning profile
→ Profile saved to Firestore: users/{userId}/profile
```

### Phase 2: Document Upload & Processing
```
User uploads 1-9 documents → Upload screen shows:
- File picker for multiple files
- Progress bar per file (0-100%)
- Total extraction progress

AI Processing Pipeline:
1. DocumentUploadService extracts text (PDF.co/CloudConvert)
2. ClaudeService analyzes document:
   - Identifies document type (textbook, notes, slides)
   - Extracts structure (chapters, topics, subtopics)
   - Identifies subject/course
   - Extracts key concepts
3. For each document:
   - Break into chapters
   - Break chapters into topics
   - Break topics into subtopics
   - Store in Firestore: documents/{docId}/structure
```

### Phase 3: Timetable Generation
```
AI analyzes:
- User's uploaded documents (courses identified)
- User's study preferences from onboarding
- Focus duration (e.g., 1 hour without interruption)

AI creates timetable:
1. Position each course on calendar
2. Calculate study duration per course based on:
   - Document size (page count, word count)
   - User's focus duration
   - User's available study hours per day
3. Create timestamps and dates
4. User can edit:
   - Change course order
   - Adjust time per subject
   - Change study dates
5. User clicks "Confirm"

AI then processes each course:
1. Create detailed study materials for each topic/subtopic
2. Generate lesson content with:
   - Title
   - Chapter name
   - Topic name
   - Subtopic name
   - Detailed explanation
   - Key points (bullet list)
   - Examples
3. Determine if lesson needs images
4. If yes, use Gemini Imagen 3 to generate educational images
5. Create 2-3 questions per lesson segment
6. Save to Firestore: study_materials/{userId}/courses/{courseId}/lessons/{lessonId}
```

### Phase 4: Daily Study Flow
```
Firebase Cloud Functions:
- Runs daily at scheduled times
- Checks timetable for today's courses
- Sends notifications before each course (10 mins before or user preference)

Study Session (Flashcard-based):
1. User clicks "Start Study" in app
2. Loads today's course from Firestore
3. Displays flashcard:
   FRONT: Lesson content (title, explanation, key points, image if any)
   - Beautiful glassmorphism UI
   - Content shown in digestible chunks
   - User reads, taps to flip
   
   BACK: 2-3 questions related to content
   - Multiple choice
   - Fill in the blank
   - Short answer
   - User answers
   - AI evaluates answer quality (0-5 scale)
   - Updates spaced repetition data
   - If answer quality < 3, marks as "weak spot"
   - Saves weak spot to: retention/{userId}/weak_spots/{spotId}

4. Next flashcard appears automatically
5. Session continues for duration (e.g., 1 hour)
6. After session ends:
   - 15-minute break notification
   - Session summary shown
   - XP awarded based on performance
   - Next course notification scheduled

Session continues until all courses for the day are complete.
```

### Phase 5: Weekly Exams
```
Every 7 days:
- AI generates comprehensive exam
- Covers ALL topics studied that week
- Question types:
  - Multiple choice (40%)
  - Essay (30%)
  - Fill-in-the-blank (30%)

Exam Duration:
- Matches average study time for each subject
- If Biology studied 1 hour daily, Biology exam = 1 hour
- If user changes study time mid-week, AI uses average

Anti-Cheating System:
1. Camera monitoring (face detection)
2. Audio monitoring (whisper detection)
3. Screen tracking (detects app switch/minimization)
4. If cheating detected:
   - AI cancels exam
   - Reduces user XP by 50%
   - Generates NEW exam with different questions
   - Restarts exam

Exam Flow:
1. User gets notification: "Weekly Exam Ready"
2. User clicks "Start Exam" in Exams tab
3. Proctored exam screen loads:
   - Camera preview (small circle in corner)
   - Question displayed as flashcard
   - Answer input below
4. User answers all questions
5. AI auto-grades during 15-minute break after exam
6. Results given at END OF DAY (not immediately)
   - All subject scores on one sheet
   - Downloadable PDF
   - Identified weaknesses listed
   - Recommendations for improvement
```

### Phase 6: Retention/Review System
```
New Navigation Button: "Review" (between Study and Exams)

Review Screen shows:
1. Weekly Review Notes:
   - AI-generated summaries of all topics covered
   - Condensed flashcards
   - Key concepts reinforcement

2. Exam Failed Sections:
   - Questions user got wrong
   - Correct answers with explanations
   - Related content for review

3. Weak Spots (Auto-detected):
   During lessons:
   - AI tracks answer quality (0-5 scale)
   - If quality < 3, adds to weak spots
   
   During exams:
   - Incorrect answers added to weak spots
   
   Weak Spot Flashcards:
   - Same format as study flashcards
   - Uses spaced repetition
   - AI never goes "too deep" - light reinforcement
   - Gradually increases difficulty as user improves

All review content in flashcard format with glassmorphism UI.
```

## 🗄️ Firestore Database Structure

```
users/
  {userId}/
    profile/
      - focusDuration: 60 (minutes)
      - learningStyle: "visual"
      - preferredStudyTime: "morning"
      - academicLevel: "undergraduate"
      - goals: ["pass exams", "master calculus"]
      - createdAt: timestamp
      - onboardingCompleted: true

documents/
  {docId}/
    - userId: string
    - fileName: string
    - uploadedAt: timestamp
    - subject: string
    - structure:
        chapters: []
        topics: []
        subtopics: []

timetables/
  {userId}/
    {timetableId}/
      - createdAt: timestamp
      - startDate: timestamp
      - courses: [
          {
            courseId: string
            courseName: string
            documentIds: []
            studyDuration: 60 (minutes)
            scheduledDates: []
            status: "active"
          }
        ]

study_materials/
  {userId}/
    courses/
      {courseId}/
        lessons/
          {lessonId}/
            - title: string
            - chapter: string
            - topic: string
            - subtopic: string
            - content: string
            - keyPoints: []
            - examples: []
            - imageUrl: string (Gemini generated)
            - questions: [
                {
                  question: string
                  type: "multiple_choice"
                  options: []
                  correctAnswer: string
                }
              ]
            - scheduledDate: timestamp
            - completed: false

study_sessions/
  {userId}/
    {sessionId}/
      - courseId: string
      - startTime: timestamp
      - endTime: timestamp
      - lessonsCompleted: []
      - answersGiven: [
          {
            lessonId: string
            questionId: string
            answer: string
            quality: 4 (0-5 scale)
            isCorrect: true
          }
        ]
      - xpEarned: 150
      - weakSpotsIdentified: []

exams/
  {userId}/
    {examId}/
      - weekNumber: 1
      - generatedAt: timestamp
      - scheduledAt: timestamp
      - subjects: []
      - duration: 180 (minutes)
      - questions: [
          {
            questionId: string
            subject: string
            type: "essay"
            question: string
            relatedTopics: []
            points: 10
          }
        ]
      - status: "pending"

exam_attempts/
  {userId}/
    {attemptId}/
      - examId: string
      - startTime: timestamp
      - endTime: timestamp
      - answers: []
      - cheatingDetected: false
      - cheatingIncidents: []
      - grade: null (set after grading)
      - feedback: null

exam_results/
  {userId}/
    {resultId}/
      - attemptId: string
      - examId: string
      - gradedAt: timestamp
      - totalScore: 85
      - subjectScores: {
          "Biology": 90,
          "Chemistry": 80
        }
      - weaknesses: []
      - recommendations: []
      - downloadUrl: string (PDF)

retention/
  {userId}/
    weak_spots/
      {spotId}/
        - topic: string
        - subtopic: string
        - identifiedAt: timestamp
        - source: "lesson" or "exam"
        - quality: 2
        - reviewCount: 0
        - spacedRepetitionData: {}
        - masteryLevel: 0.3 (0-1)
    
    weekly_reviews/
      {weekId}/
        - weekNumber: 1
        - topics: []
        - summaryContent: string
        - flashcards: []
        - generatedAt: timestamp

notifications/
  {userId}/
    {notificationId}/
      - type: "study_reminder" | "exam_notification" | "break_time"
      - title: string
      - body: string
      - scheduledFor: timestamp
      - sent: false
      - data: {}
```

## 🤖 AI Knowledge Graph System

### Preventing Hallucinations
```dart
// AI verification system
class AIKnowledgeGraph {
  // For every AI-generated content:
  1. Verify against source documents
  2. Cross-reference with multiple sources
  3. Check consistency with previous content
  4. Validate factual accuracy
  5. Flag uncertain content for review
  
  // Never generate:
  - Content not in source documents
  - Contradictory information
  - Unverified facts
}
```

### AI Grading System
```dart
// Guaranteed grading for all exams
class AIAutoGrader {
  // After exam completion:
  1. Parse all answers (15-min break period)
  2. Grade multiple choice instantly
  3. Use Claude to grade essays:
     - Compare to model answers
     - Check key concepts mentioned
     - Evaluate argument structure
     - Assign partial credit
  4. Grade fill-in-the-blank with fuzzy matching
  5. Generate detailed feedback
  6. Compile results sheet
  7. Save to Firestore
  8. Notify user when ready
}
```

## 📱 Navigation Structure

```
Bottom Navigation (5 tabs):
1. Home/Dashboard
2. Study (Flashcard sessions)
3. Timetable
4. Review (NEW - for retention/weak spots)
5. Exams
```

## 🎨 UI Requirements

All screens use:
- Glassmorphism design
- Gradient backgrounds
- Smooth animations
- Responsive typography
- Beautiful flashcard layouts with flip animations

## 🔔 Notification System

```
Types:
1. Study reminders (before each course)
2. Break notifications (after each session)
3. Exam notifications (weekly)
4. Achievement notifications (XP, streaks)
5. Review reminders (for weak spots)

Implementation:
- Firebase Cloud Messaging for push notifications
- Local notifications for scheduled reminders
- In-app notifications
```

## ⚙️ Implementation Strategy

### DO NOT CREATE NEW FILES
- Use existing files only
- Update and enhance existing implementations
- Only create new file if ABSOLUTELY no related file exists

### Enterprise Standards
- Real backend services (Firebase, Claude, Gemini)
- NO mock data
- NO hardcoded data
- NO TODOs
- Full error handling
- Comprehensive logging
- Type-safe implementations

### Next Steps
1. Read IMPLEMENTATION_ARCHITECTURE_FLOW.md
2. Read IMPLEMENTATION_CHECKLIST.md
3. Follow phase-by-phase implementation
4. Test each phase before moving to next

---

**STATUS**: Guide created - Ready for implementation
**LAST UPDATED**: November 5, 2025
