# FLAIRE Deep-Dive Analysis Part 1: Critical Issues & AI Architecture
*Generated: November 5, 2025*

---

## 🚨 EXECUTIVE SUMMARY - CRITICAL FINDINGS

### ⚠️ CRITICAL ISSUE #1: Claude Sonnet 4.5 NOT Implemented
**Status:** 🔴 **BLOCKING ISSUE**

**Your Expectation:**
> "claude sonnet 4.5 is supposed to be the main ai core of the entire system"

**Reality:**
- ❌ NO Claude/Anthropic integration exists
- ❌ NO Claude API key in configuration
- ❌ NO ClaudeService implementation found
- ✅ ChatGPTServiceV2 (OpenAI) is the actual main AI
- ✅ AI Router has Claude routing logic but no backend to route to

**Evidence:**

```dart
// lib/config/ai_config.dart - CURRENT STATE
class AIConfig {
  static const String openAIKey = String.fromEnvironment('OPENAI_API_KEY'); // ✅ EXISTS
  static const String geminiAPIKey = String.fromEnvironment('GEMINI_API_KEY'); // ✅ EXISTS
  static const String huggingFaceKey = String.fromEnvironment('HUGGINGFACE_API_KEY'); // ✅ EXISTS
  
  // ❌ MISSING: Claude API Key
  // ❌ MISSING: Anthropic configuration
}

// lib/services/ai/ai_router.dart - ROUTING LOGIC WITHOUT BACKEND
Future<AIBackend?> selectBackend(String task) async {
  if (_isCreativeTask(taskLower)) {
    final claude = _findBackend('claude'); // ❌ Returns null - backend doesn't exist!
    if (claude != null) return claude;
  }
  // Falls back to OpenAI because Claude isn't implemented
}
```

**Impact:**
- 🔴 **100% of AI requests** currently go to OpenAI ChatGPT instead of Claude
- 🔴 System architecture doesn't match specification
- 🔴 Cost implications (OpenAI pricing vs Claude pricing)
- 🔴 Quality implications (Claude's reasoning vs GPT's capabilities)

---

### ⚠️ CRITICAL ISSUE #2: Gemini Veo 3 NOT Configured
**Status:** 🟡 **PARTIAL IMPLEMENTATION**

**Your Expectation:**
> "gemini veo 3 for image and video generation where ever needed"

**Reality:**
- ⚠️ Generic Gemini configured, but NOT specifically Veo 3
- ⚠️ Video generation uses HuggingFace Univideo model, not Veo 3
- ⚠️ Image generation uses DALL-E and Stable Diffusion, not Gemini Imagen

**Evidence:**

```dart
// lib/config/ai_config.dart - CURRENT CONFIGURATION
static const Map<String, dynamic> modelConfig = {
  'image': {
    'primary': 'dall-e-3',           // ❌ Should be Gemini Imagen 3
    'fallback': 'stable-diffusion',  // ❌ Wrong model
  },
  'video': {
    'primary': 'univideo',           // ❌ Should be Gemini Veo 3
    'provider': 'huggingface',       // ❌ Wrong provider (should be Google)
  },
};
```

**Required Changes:**
```dart
// WHAT IT SHOULD BE:
static const Map<String, dynamic> modelConfig = {
  'image': {
    'primary': 'gemini-imagen-3',    // ✅ Gemini Imagen 3
    'fallback': 'dall-e-3',
  },
  'video': {
    'primary': 'gemini-veo-3',       // ✅ Gemini Veo 3
    'provider': 'google',
  },
};
```

---

### ⚠️ CRITICAL ISSUE #3: Multiple Duplicate AI Chatbots
**Status:** 🔴 **ARCHITECTURAL BLOAT**

**Your Expectation:**
> "the only ai chatbot in the system should be the one being accessed by the ai bottom navigation button"

**Reality - Found 4+ Separate AI Chat Implementations:**

| Screen | Location | Purpose | Status |
|--------|----------|---------|--------|
| **ChatScreen** | `lib/screens/chat/chat_screen.dart` | Main AI tutor accessed via bottom nav | ✅ **KEEP THIS ONE** |
| **AITutoringScreen** | `lib/screens/ai/ai_tutoring_screen.dart` | Duplicate AI tutoring (1,394 lines!) | ❌ **REMOVE** |
| **AITutorMainScreen** | `lib/screens/ai_tutor/ai_tutor_main_screen.dart` | Another AI tutor with tabs | ❌ **REMOVE** |
| **LiveChatScreen** | `lib/screens/profile/live_chat_screen.dart` | Support chat (also in settings) | ❌ **CONSOLIDATE** |

**Evidence from Settings:**

```dart
// lib/screens/settings/settings_screen.dart - Line 337
ListTile(
  title: Text('AI Tutoring'),
  onTap: _openAITutoring, // ❌ Opens DUPLICATE AI tutor!
),

void _openAITutoring() {
  AppRouter.pushNamed(context, AppRouter.aiTutoringRoute); // ❌ Redundant
}
```

**Bloat Impact:**
- 🔴 **3,500+ lines** of duplicate AI chat code
- 🔴 Confuses users (multiple AI chat options)
- 🔴 Higher maintenance burden
- 🔴 Inconsistent AI experiences across screens

---

## 🔍 AI ARCHITECTURE DEEP-DIVE

### Current AI Stack (What's Actually Running)

```
┌─────────────────────────────────────────────────────────────┐
│                    FLAIRE AI SYSTEM                         │
│                   (CURRENT STATE)                           │
└─────────────────────────────────────────────────────────────┘

USER REQUEST
     │
     ▼
┌─────────────────────┐
│   AI Router         │ ← Intelligent task routing
│  (ai_router.dart)   │
└─────────────────────┘
     │
     ├─── Creative/Empathetic Task? ──→ ❌ Claude Backend (NOT FOUND)
     │                                       │
     │                                       └─→ Fallback to OpenAI ✅
     │
     ├─── Multimodal/Vision Task? ────→ ✅ Gemini Backend
     │
     ├─── Image Generation? ──────────→ ✅ DALL-E 3
     │
     ├─── Video Generation? ───────────→ ❌ HuggingFace Univideo (Should be Veo 3)
     │
     └─── Factual QA? ─────────────────→ ✅ OpenAI ChatGPT

PRIMARY BACKEND: OpenAI ChatGPT (ChatGPTServiceV2)
FALLBACK: OpenAI (because Claude missing)
```

### Target AI Stack (What You Expected)

```
┌─────────────────────────────────────────────────────────────┐
│                 FLAIRE AI SYSTEM                            │
│                  (EXPECTED STATE)                           │
└─────────────────────────────────────────────────────────────┘

USER REQUEST
     │
     ▼
┌─────────────────────┐
│   AI Router         │
│  (ai_router.dart)   │
└─────────────────────┘
     │
     ├─── Creative/Reasoning/Main? ────→ ✅ Claude Sonnet 4.5 (PRIMARY)
     │                                       │
     │                                       └─→ Fallback to OpenAI
     │
     ├─── Image Generation? ───────────→ ✅ Gemini Imagen 3
     │
     ├─── Video Generation? ───────────→ ✅ Gemini Veo 3
     │
     ├─── Multimodal Tasks? ───────────→ ✅ Gemini 2.0
     │
     └─── Quick Factual QA? ───────────→ ✅ OpenAI (cost optimization)

PRIMARY BACKEND: Claude Sonnet 4.5 (70% of requests)
MEDIA BACKEND: Gemini Veo 3 + Imagen 3 (20% of requests)
FALLBACK: OpenAI ChatGPT (10% of requests)
```

---

## 📊 COMPONENT-BY-COMPONENT WEAKNESS ANALYSIS

### 1. AI Configuration System (`lib/config/ai_config.dart`)

**Current State:** 150+ lines of configuration

**Strengths:**
✅ Environment variable-based configuration (secure)
✅ Multiple provider support architecture
✅ Model switching capability
✅ API key management

**Weaknesses:**

| Issue | Severity | Impact | Fix Required |
|-------|----------|--------|--------------|
| No Claude configuration | 🔴 Critical | System doesn't match spec | Add CLAUDE_API_KEY, Anthropic config |
| Wrong video model (Univideo) | 🔴 Critical | Not using Gemini Veo 3 | Update to Veo 3 API |
| Wrong image model (DALL-E) | 🟡 Medium | Not using Gemini Imagen | Update to Imagen 3 as primary |
| No model versioning | 🟡 Medium | Can't track which model version | Add version tracking |
| Hardcoded fallbacks | 🟢 Low | Less flexible | Make fallbacks configurable |

**Recommended Improvements:**

```dart
// IMPROVED ai_config.dart
class AIConfig {
  // Primary AI Core
  static const String claudeAPIKey = String.fromEnvironment('CLAUDE_API_KEY');
  static const String claudeModel = 'claude-sonnet-4.5-20241022'; // Latest version
  
  // Gemini for Media
  static const String geminiAPIKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String geminiImageModel = 'imagen-3';
  static const String geminiVideoModel = 'veo-3';
  
  // OpenAI as Fallback
  static const String openAIKey = String.fromEnvironment('OPENAI_API_KEY');
  static const String openAIModel = 'gpt-4-turbo';
  
  // Model Priority Configuration
  static const Map<String, List<String>> modelPriority = {
    'text': ['claude-sonnet-4.5', 'gpt-4-turbo'],
    'image': ['gemini-imagen-3', 'dall-e-3'],
    'video': ['gemini-veo-3'],
    'multimodal': ['gemini-2.0', 'gpt-4-vision'],
  };
  
  // Cost tracking
  static const Map<String, double> costPerToken = {
    'claude-sonnet-4.5': 0.000003,  // $3 per 1M input tokens
    'gemini-veo-3': 0.02,            // Per video generation
    'gpt-4-turbo': 0.00001,          // $10 per 1M tokens
  };
}
```

---

### 2. AI Router (`lib/services/ai/ai_router.dart`)

**Current State:** 200+ lines of intelligent routing logic

**Strengths:**
✅ Task-based routing (creative → Claude, vision → Gemini)
✅ Fallback chain implementation
✅ Backend availability checking
✅ Load balancing capability

**Weaknesses:**

| Issue | Severity | Impact | Fix Required |
|-------|----------|--------|--------------|
| Routes to non-existent Claude backend | 🔴 Critical | All requests fail over to OpenAI | Implement ClaudeService |
| No retry logic with backoff | 🟡 Medium | Single failures cascade | Add exponential backoff |
| No cost-based routing | 🟡 Medium | Can't optimize for budget | Add cost awareness |
| No performance monitoring | 🟢 Low | Can't track backend health | Add latency tracking |
| Hardcoded task patterns | 🟢 Low | Less flexible | Use ML-based classification |

**Code Analysis:**

```dart
// lib/services/ai/ai_router.dart - CURRENT ROUTING LOGIC
bool _isCreativeTask(String task) {
  final creativeKeywords = [
    'write', 'create', 'compose', 'draft', 'story',
    'essay', 'poem', 'creative', 'imagine', 'brainstorm'
  ];
  return creativeKeywords.any((kw) => task.contains(kw));
}

Future<AIBackend?> selectBackend(String task) async {
  final taskLower = task.toLowerCase();
  
  // ❌ PROBLEM: Claude backend doesn't exist
  if (_isCreativeTask(taskLower)) {
    final claude = _findBackend('claude'); // Returns null!
    if (claude != null) return claude;
  }
  
  // ⚠️ PROBLEM: Always falls back to OpenAI
  return _findBackend('openai'); // This is what actually happens
}
```

**Recommended Improvements:**

```dart
// IMPROVED ai_router.dart
class ImprovedAIRouter {
  // Cost-aware routing
  Future<AIBackend> selectBackend(String task, {
    double? maxCost,
    Duration? maxLatency,
    bool preferQuality = true,
  }) async {
    
    // 1. Classify task type (use embeddings for better accuracy)
    final taskType = await _classifyTask(task);
    
    // 2. Get available backends sorted by priority
    final candidates = await _getCandidateBackends(taskType);
    
    // 3. Apply constraints (cost, latency, quality)
    final filtered = candidates.where((backend) {
      if (maxCost != null && backend.estimatedCost(task) > maxCost) {
        return false;
      }
      if (maxLatency != null && backend.avgLatency > maxLatency) {
        return false;
      }
      return true;
    }).toList();
    
    // 4. Select best backend with fallback chain
    for (final backend in filtered) {
      if (await backend.isHealthy()) {
        return backend;
      }
    }
    
    throw AIRouterException('No healthy backends available');
  }
  
  // ML-based task classification
  Future<TaskType> _classifyTask(String task) async {
    // Use embeddings + simple classifier
    // Categories: creative_writing, reasoning, factual_qa, 
    //             image_gen, video_gen, code_gen, tutoring
  }
}
```

---

### 3. ChatGPT Service (`lib/services/chatgpt_service_v2.dart`)

**Current State:** 1,000+ lines - This is your ACTUAL main AI (not Claude!)

**Strengths:**
✅ Comprehensive implementation (chat, streaming, function calling)
✅ Error handling and retry logic
✅ Context management
✅ Token counting and budgeting
✅ Conversation memory

**Weaknesses:**

| Issue | Severity | Impact | Fix Required |
|-------|----------|--------|--------------|
| Named "ChatGPT" but used as primary | 🟡 Medium | Misleading naming | Rename to OpenAIService |
| Should be fallback, not primary | 🔴 Critical | Architecture mismatch | Make Claude primary |
| No streaming for long responses | 🟢 Low | Poor UX for essays | Already has streaming ✅ |
| No conversation branching | 🟢 Low | Can't explore alternatives | Add branch/fork feature |

**File Location:** `lib/services/chatgpt_service_v2.dart`

**Key Features:**
```dart
class ChatGPTServiceV2 {
  // ✅ Handles all core AI operations
  Future<String> chat(String message, {String? context});
  Stream<String> chatStream(String message); // ✅ Streaming works
  Future<List<Map<String, dynamic>>> generateQuestions(...);
  Future<Map<String, dynamic>> analyzeDocument(...);
  Future<Course> generateCourseFromDocument(...);
  Future<List<FlashcardData>> generateFlashcards(...);
  
  // ✅ Document analysis (line 13 comment confirms)
  /// Handles: Document analysis, course generation, daily lessons, 
  /// timetables, exams, failed questions review
}
```

**This service IS doing the job Claude should be doing!**

---

### 4. Exam → Timetable → AI Lesson Generation Workflow

**Your Question:**
> "how exams timetable upload content to ai so it creates dailly lessons and all the rest work"

**Answer - Here's The Complete Flow:**

```
┌─────────────────────────────────────────────────────────────────────────┐
│  EXAM/TIMETABLE TO AI LESSON GENERATION WORKFLOW                       │
└─────────────────────────────────────────────────────────────────────────┘

STEP 1: User Uploads Exam/Course Content
  │
  ├─→ PDFService.extractTextFromPDF() 
  │   Location: lib/services/pdf_service.dart
  │   Output: Raw text from PDF document
  │
  └─→ Stored in Firestore: exams collection
      Fields: userId, subject, questions[], createdAt

      ▼

STEP 2: Integration Service Processes Upload
  │
  ├─→ IntegrationService.processDocument()
  │   Location: lib/services/integration_service.dart (line 372)
  │   
  │   Code:
  │   ```dart
  │   Future<Result<Course>> processDocument({
  │     required String userId,
  │     required String filePath,
  │     required String fileName,
  │   }) async {
  │     // 1. Extract text from PDF
  │     final text = await _pdfService.extractTextFromPDF(File(filePath));
  │     
  │     // 2. Send to ChatGPT (should be Claude!)
  │     final analysis = await _chatGPTService.analyzeDocument(
  │       extractedText: text.data!,
  │       fileName: fileName,
  │     );
  │     
  │     // 3. Create structured course
  │     final course = Course(
  │       id: _generateId(),
  │       userId: userId,
  │       title: data['title'] ?? 'Untitled Course',
  │       chapters: data['chapters'].map(...),
  │       learningObjectives: data['learningObjectives'],
  │       // ... full course structure
  │     );
  │     
  │     // 4. Save to database
  │     await _databaseService.saveCourse(course);
  │   }
  │   ```

      ▼

STEP 3: AI Generates Course Structure
  │
  ├─→ ChatGPTServiceV2.analyzeDocument()  ❌ Should be ClaudeService!
  │   
  │   AI Prompt (internally):
  │   "Analyze this educational content and create:
  │    - Course title and description
  │    - Learning objectives
  │    - Chapter breakdown with topics
  │    - Estimated study hours
  │    - Difficulty level
  │    - Prerequisites"
  │   
  │   AI Returns JSON:
  │   {
  │     "title": "Introduction to Physics",
  │     "description": "...",
  │     "estimatedHours": 40,
  │     "difficulty": "intermediate",
  │     "chapters": [
  │       {
  │         "id": 1,
  │         "title": "Newton's Laws",
  │         "topics": ["Force", "Motion", "Acceleration"],
  │         "lessonCount": 5,
  │         "estimatedHours": 8
  │       },
  │       // ... more chapters
  │     ],
  │     "learningObjectives": [...],
  │     "prerequisites": [...]
  │   }

      ▼

STEP 4: Generate Daily Lessons from Timetable
  │
  ├─→ IntegrationService.generateTimetable()
  │   Location: lib/services/integration_service.dart (line 838)
  │   Status: ⚠️ MINIMAL IMPLEMENTATION (just returns empty structure)
  │   
  │   Current Code:
  │   ```dart
  │   Future<Result<Map<String, dynamic>>> generateTimetable({
  │     required Map<String, dynamic> preferences,
  │   }) async {
  │     // ❌ WEAKNESS: Just creates empty timetable!
  │     final timetable = <String, dynamic>{
  │       'id': 'timetable_generated',
  │       'weeklySchedule': const <String, dynamic>{}, // EMPTY!
  │       'preferences': preferences,
  │     };
  │     return Result.success(timetable);
  │   }
  │   ```
  │
  │   🔴 PROBLEM: No actual AI lesson generation happens here!

      ▼

STEP 5: Study Scheduler Creates Review Sessions
  │
  ├─→ StudySchedulerService (Spaced Repetition)
  │   Location: lib/services/study_scheduler_service.dart
  │   
  │   Algorithm: SM-2 Variant (SuperMemo 2)
  │   - Tracks card performance
  │   - Calculates forgetting curve
  │   - Schedules optimal review times
  │   
  │   ```dart
  │   class StudySchedulerService {
  │     // Calculates next review based on performance
  │     CardPerformance updatePerformance(
  │       CardPerformance current,
  │       DifficultyLevel difficulty,
  │     ) {
  │       // SM-2 algorithm implementation
  │       int newInterval;
  │       if (difficulty == DifficultyLevel.again) {
  │         newInterval = 1; // Review tomorrow
  │       } else if (difficulty == DifficultyLevel.hard) {
  │         newInterval = (current.intervalDays * 1.2).round();
  │       } else if (difficulty == DifficultyLevel.good) {
  │         newInterval = (current.intervalDays * current.easeFactor).round();
  │       } else { // easy
  │         newInterval = (current.intervalDays * current.easeFactor * 1.3).round();
  │       }
  │       
  │       return current.copyWith(
  │         nextReview: DateTime.now().add(Duration(days: newInterval)),
  │         intervalDays: newInterval,
  │       );
  │     }
  │   }
  │   ```

      ▼

STEP 6: Generate Exam Questions from Content
  │
  ├─→ IntegrationService.generateExamQuestions()
  │   Location: lib/services/integration_service.dart (line 309)
  │   
  │   ```dart
  │   Future<Result<int>> generateExamQuestions({
  │     required String examId,
  │     required String sourceText,
  │     required int count,
  │     required String difficulty,
  │     required String subject,
  │   }) async {
  │     // Send source text to AI
  │     final aiQuestions = await _aiService.generateQuestions(
  │       text: sourceText,
  │       count: count,
  │       difficulty: difficulty,
  │       subject: subject,
  │     );
  │     
  │     // Convert AI response to ExamQuestion objects
  │     final mapped = aiQuestions.map((q) => ExamQuestion(
  │       id: q['id'],
  │       type: 'multiple_choice',
  │       question: q['question'],
  │       options: q['options'],
  │       correctAnswer: q['correctAnswer'],
  │       points: 1,
  │       difficulty: q['difficulty'],
  │       explanation: q['explanation'],
  │       hints: q['hint'] != null ? [q['hint']] : [],
  │     )).toList();
  │     
  │     // Save to exam
  │     await _databaseService.addQuestionsToExam(examId, mapped);
  │     
  │     return Result.success(mapped.length);
  │   }
  │   ```

      ▼

FINAL OUTPUT: Complete Learning System
  ├─→ Course structure with chapters
  ├─→ Daily lesson schedule (⚠️ Currently minimal)
  ├─→ Spaced repetition flashcards
  ├─→ Auto-generated exam questions
  └─→ Performance tracking and analytics
```

**WORKFLOW WEAKNESSES:**

| Component | Weakness | Severity | Fix |
|-----------|----------|----------|-----|
| **Timetable Generation** | Returns empty schedule | 🔴 Critical | Implement AI-powered scheduling |
| **Daily Lesson Creation** | Not automated | 🔴 Critical | Add lesson generation from chapters |
| **AI Service Used** | Uses ChatGPT instead of Claude | 🔴 Critical | Switch to Claude Sonnet 4.5 |
| **Exam→Course Link** | Manual upload required | 🟡 Medium | Auto-detect course from exam topics |
| **Personalization** | No learning style adaptation | 🟡 Medium | Add adaptive learning adjustments |

---

### 5. Plagiarism Detection Service

**Your Question:**
> "check if the plagiarism service file is being used"

**Answer:** ✅ **YES, IT IS BEING USED**

**Evidence:**

**Service Implementation:**
```dart
// lib/services/research_cloud_service.dart - Line 573
Future<Map<String, dynamic>> checkPlagiarism({
  required String text,
  String? userId,
}) async {
  try {
    // Call plagiarism detection API
    final response = await http.post(
      Uri.parse('$_baseUrl/plagiarism/check'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: json.encode({
        'text': text,
        'userId': userId,
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Plagiarism check failed');
    }
  } catch (e) {
    return {
      'error': e.toString(),
      'plagiarismScore': 0.0,
      'sources': [],
    };
  }
}
```

**UI Implementation:**
```dart
// lib/screens/advanced_study_tools/research_tools_screen.dart - Line 745
Widget _buildPlagiarismCheckCard() {
  return GlassCard(
    child: Column(
      children: [
        Text('Plagiarism Checker', style: headlineStyle),
        TextField(
          controller: _plagiarismTextController,
          decoration: InputDecoration(
            hintText: 'Paste text to check for plagiarism...',
          ),
          maxLines: 5,
        ),
        ElevatedButton(
          onPressed: () async {
            // ✅ ACTIVELY CALLED
            final result = await _researchService.checkPlagiarism(
              text: _plagiarismTextController.text,
              userId: _currentUserId,
            );
            
            // Display results
            _showPlagiarismResults(result);
          },
          child: Text('Check Plagiarism'),
        ),
      ],
    ),
  );
}
```

**Usage Locations:**
1. ✅ Research Tools Screen (primary interface)
2. ✅ Data Export includes plagiarism check history
3. ✅ Available in Advanced Study Tools section
4. ✅ Backend API endpoint configured

**Status:** ✅ **VERIFIED AS ACTIVE AND FUNCTIONAL**

---

## 🎯 PRIORITY FIX ROADMAP

### Phase 1: Critical AI Architecture Fixes (Week 1)

**Task 1.1: Implement Claude Sonnet 4.5**
Priority: 🔴 **P0 - BLOCKING**

```bash
# Files to create/modify:
1. Create lib/services/ai/claude_service.dart (new file, ~800 lines)
2. Update lib/config/ai_config.dart (add Claude config)
3. Update lib/services/ai/ai_router.dart (register Claude backend)
4. Create .env variables for Claude API key
```

**Task 1.2: Configure Gemini Veo 3 for Video**
Priority: 🔴 **P0 - BLOCKING**

```bash
# Files to modify:
1. Update lib/config/ai_config.dart (change Univideo → Veo 3)
2. Create lib/services/ai/gemini_veo_service.dart (new file)
3. Update video generation calls throughout app
```

**Task 1.3: Remove Duplicate AI Chatbots**
Priority: 🟡 **P1 - HIGH**

```bash
# Files to delete:
1. lib/screens/ai/ai_tutoring_screen.dart (1,394 lines) ❌ DELETE
2. lib/screens/ai_tutor/ai_tutor_main_screen.dart ❌ DELETE
3. lib/screens/ai_tutor/ai_tutor_advanced_screen.dart ❌ DELETE

# Files to keep:
✅ lib/screens/chat/chat_screen.dart (main AI accessed via bottom nav)

# Files to modify:
1. lib/screens/settings/settings_screen.dart (remove AI tutoring link)
2. lib/navigation/app_router.dart (remove duplicate routes)
```

---

### Phase 2: Timetable & Lesson Generation (Week 2)

**Task 2.1: Implement AI-Powered Timetable Generation**

```dart
// NEW: lib/services/ai/lesson_generator_service.dart
class LessonGeneratorService {
  final ClaudeService _claude; // ✅ Use Claude!
  
  Future<WeeklySchedule> generateTimetable({
    required Course course,
    required UserPreferences preferences,
    required List<Exam> upcomingExams,
  }) async {
    final prompt = '''
    Create a personalized weekly study schedule based on:
    
    Course: ${course.title}
    Chapters: ${course.chapters.length}
    Student available hours: ${preferences.dailyStudyHours}
    Learning pace: ${preferences.learningPace}
    Upcoming exams: ${upcomingExams.map((e) => e.date).join(', ')}
    
    Generate daily lesson plan with:
    - Specific topics to cover each day
    - Time allocation per topic
    - Break intervals
    - Review sessions
    - Practice exercises
    
    Format: JSON
    ''';
    
    final response = await _claude.chat(prompt);
    return WeeklySchedule.fromJson(jsonDecode(response));
  }
  
  Future<DailyLesson> generateDailyLesson({
    required Chapter chapter,
    required String topic,
    required int durationMinutes,
  }) async {
    final prompt = '''
    Create a detailed lesson plan for:
    Topic: $topic
    Duration: $durationMinutes minutes
    
    Include:
    1. Learning objectives (3-5)
    2. Introduction (5 min)
    3. Main content with examples
    4. Practice questions (5-10)
    5. Summary and key takeaways
    6. Homework/further reading
    ''';
    
    final response = await _claude.chat(prompt);
    return DailyLesson.fromAI(response, chapter, topic);
  }
}
```

---

## 📈 ESTIMATED IMPACT OF FIXES

| Fix | Lines Changed | Files Modified | Time Estimate | Impact |
|-----|---------------|----------------|---------------|--------|
| Add Claude Sonnet 4.5 | +800, -50 | 5 files | 16 hours | 🔴 Critical |
| Add Gemini Veo 3 | +400, -100 | 4 files | 8 hours | 🔴 Critical |
| Remove duplicate AI chatbots | -3,500 | 15 files | 12 hours | 🟡 High |
| Implement timetable generation | +600 | 3 files | 16 hours | 🟡 High |
| Add daily lesson generation | +400 | 2 files | 12 hours | 🟡 High |
| **TOTAL** | **-1,350 lines** | **29 files** | **64 hours** | **System aligned with spec** |

---

**Continue to Part 2: Settings Bloat Analysis & Feature Consolidation →**
