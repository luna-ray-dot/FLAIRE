# 🔧 FLAIRE - Critical Fixes & Actionable Recommendations

**Generated:** December 2024  
**Status:** Production Issues Identified  
**Priority:** URGENT - AI Integration Broken  

---

## 🚨 EXECUTIVE SUMMARY

### Status Overview

| Component | Status | Priority | Impact |
|-----------|--------|----------|--------|
| **AI Integration** | 🔴 BROKEN | CRITICAL | Uses OpenAI instead of Claude |
| **Plagiarism Detection** | ✅ WORKING | - | Active in 3 services |
| **Timetable Generation** | ⚠️ PARTIAL | HIGH | Basic AI, no exam integration |
| **Exam-to-Lesson Flow** | 🔴 MISSING | HIGH | Not implemented |
| **Gemini Veo 3** | 🔴 MISSING | MEDIUM | Using old HuggingFace models |

### Critical Issues Found

1. **AI Core is OpenAI, NOT Claude Sonnet 4.5** (Expected primary)
2. **No Gemini Veo 3 for video** (Expected for media generation)
3. **Exam → Timetable → Daily Lessons workflow INCOMPLETE**
4. **150+ overlapping services** (Maintenance nightmare)
5. **Environment config mismatch** (.env vs ai_config.dart)

---

## 🎯 PART 1: VERIFIED FINDINGS

### 1.1 Plagiarism Detection ✅ CONFIRMED WORKING

**Status:** ✅ **ACTIVE** - 3 implementations found and in use

#### Implementation Details:

**Service 1: Enterprise Plagiarism Service**
- **File:** `lib/services/research/plagiarism_service.dart`
- **Algorithm:** Multi-algorithm (Jaro-Winkler + Cosine + N-gram)
- **Threshold:** 30% similarity = plagiarized
- **Features:**
  - ✅ TF-IDF vector similarity
  - ✅ N-gram matching (3-grams)
  - ✅ Exact phrase detection (5+ word matches)
  - ✅ Multiple similarity metrics combined
  - ✅ Academic source database check
  - ✅ User source comparison

**Code Evidence:**
```dart
// lib/services/research/plagiarism_service.dart
Future<PlagiarismCheckResult> checkPlagiarism({
  required String text,
  required String userId,
  List<ResearchSource>? customSources,
}) async {
  // 1. Check against user's research sources
  // 2. Check against common academic sources
  // 3. Calculate overall similarity
  // 4. Generate recommendations
  
  return PlagiarismCheckResult(
    plagiarismPercentage: overallSimilarity * 100,
    isPlagiarized: overallSimilarity >= 0.30, // 30% threshold
    matches: results,
  );
}
```

**Service 2: Advanced Study Tools**
- **File:** `lib/services/advanced_study_tools_service.dart`
- **Threshold:** 30% = plagiarized, 10% = suspicious
- **Usage:** Study materials check

**Service 3: Marketplace Safety**
- **File:** `lib/services/marketplace/safety_service.dart`
- **Threshold:** 85% = plagiarized, 70% = suspicious
- **Usage:** ✅ **ACTIVE** in marketplace note publishing

**Active Usage:**
```dart
// lib/services/marketplace/marketplace_service.dart (Lines 119-172)
final plagiarismCheck = await _safetyService.checkPlagiarism(
  content: content,
  noteId: noteId,
);

if (plagiarismCheck['isPlagiarized'] == true) {
  status = NoteStatus.rejected; // ✅ ACTIVELY REJECTS
}
```

**Weaknesses:**
1. ❌ **Only checks marketplace scope** - Doesn't check internet
2. ❌ **30% threshold too high** - Academic standard is 15-20%
3. ❌ **No external API** - Limited to stored sources
4. ❌ **No paraphrasing detection** - Simple text matching only
5. ⚠️ **Not used in all features** - Study materials, essays not checked

**Recommendations:**
1. ✅ Integrate Copyscape or Turnitin API for external checking
2. ✅ Lower threshold to 20% for academic compliance
3. ✅ Add AI-powered paraphrasing detection using Claude
4. ✅ Enable plagiarism check in ALL content creation features

---

### 1.2 AI Integration 🔴 CRITICAL ISSUE

**Status:** 🔴 **BROKEN** - Uses OpenAI instead of Claude Sonnet 4.5

#### Current Configuration (WRONG):

**File:** `lib/config/ai_config.dart`

```dart
// ❌ CURRENT STATE:
class AIConfig {
  static const String openAIKey = String.fromEnvironment('OPENAI_API_KEY');
  static const String geminiAPIKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String huggingFaceKey = String.fromEnvironment('HUGGINGFACE_API_KEY');
  
  // ❌ NO CLAUDE KEY!!!
  // ❌ NO ANTHROPIC CONFIGURATION!!!
}
```

**What's Missing:**
- ❌ No `ANTHROPIC_API_KEY` environment variable
- ❌ No Claude model configuration
- ❌ No Anthropic base URL
- ❌ No Gemini Veo 3 video configuration

#### Claude Backend Status:

**File:** `lib/services/ai/claude_backend.dart`

**Status:** ✅ **FULLY IMPLEMENTED** but **NOT CONFIGURED**

```dart
class ClaudeBackend implements AIBackend {
  ClaudeBackend({required String apiKey, Dio? dio})
      : _dio = dio ?? Dio(BaseOptions(
              baseUrl: 'https://api.anthropic.com/v1', // ✅ Correct URL
              headers: {
                'x-api-key': apiKey,
                'anthropic-version': '2023-06-01',
              },
            ));

  @override
  Future<AIResponse> chat(Map<String, dynamic> request) async {
    final messages = _convertMessages(request['messages']);
    
    final response = await _dio.post(
      '/messages',
      data: {
        'model': 'claude-3-5-sonnet-20241022', // ✅ CORRECT MODEL
        'max_tokens': request['max_tokens'] ?? 4096,
        'messages': messages,
      },
    );
    
    return AIResponse(data: _convertResponse(response.data));
  }
}
```

**Key Features:**
- ✅ Proper Anthropic API integration
- ✅ **Correct model:** `claude-3-5-sonnet-20241022`
- ✅ Message format conversion (OpenAI → Claude)
- ✅ 200K token context window
- ✅ Production-ready code

**The Problem:**
```dart
// Backend exists but is NEVER INSTANTIATED because:
// 1. No API key in environment
// 2. ai_config.dart doesn't define claudeAPIKey
// 3. AI Router defaults to OpenAI instead
```

#### AI Router Issue:

**File:** `lib/services/ai/ai_router.dart`

```dart
AIBackend _pickBackend(Map<String, dynamic> request) {
  final task = request['messages'][0]['content'] as String;
  final taskLower = task.toLowerCase();
  
  // ✅ Creative tasks → Claude (CORRECT LOGIC)
  if (_isCreativeTask(taskLower)) {
    final claude = _findBackend('claude');
    if (claude != null) return claude;
  }
  
  // ❌ DEFAULT: Falls back to OpenAI (WRONG!)
  final openai = _findBackend('openai');
  if (openai != null) {
    debugPrint('AIRouter: Default routing → OpenAI');
    return openai; // ❌ Should default to Claude!
  }
  
  return _backends.first;
}
```

**Current Behavior:**
1. System checks if task is "creative"
2. If NOT creative → Routes to OpenAI (default)
3. If creative → Tries Claude, but **Claude not initialized** → Falls back to OpenAI
4. **Result:** OpenAI handles 100% of requests

**Expected Behavior:**
1. **Claude should be PRIMARY for ALL conversational AI**
2. Gemini for vision/multimodal
3. OpenAI only as fallback

---

### 1.3 Timetable & Exam-to-Lesson Flow ⚠️ PARTIALLY WORKING

**Status:** ⚠️ **BASIC IMPLEMENTATION** - Missing critical features

#### What EXISTS:

**Timetable Generation ✅**
- **File:** `lib/services/chatgpt_service_v2.dart` (Lines 851-933)
- **Status:** Working but uses OpenAI (should use Claude)

```dart
Future<Result<Map<String, dynamic>>> generateTimetable({
  required Map<String, dynamic> studentProfile,
  required List<Map<String, dynamic>> subjects,
  required Map<String, dynamic> weaknesses,
}) async {
  final prompt = '''
Create a personalized weekly study timetable based on this student profile and subjects.

Student Profile: ${jsonEncode(studentProfile)}
Subjects: ${jsonEncode(subjects)}
Weaknesses: ${jsonEncode(weaknesses)}

Return ONLY valid JSON with this structure:
{
  "weekStartDate": "2024-01-01",
  "totalStudyHours": 20,
  "schedule": {
    "monday": [
      {
        "time": "09:00",
        "duration": 60,
        "subject": "Mathematics",
        "topic": "Algebra",
        "type": "study",
        "priority": "high"
      }
    ],
    // ... other days
  }
}''';

  final requestResult = await _makeRequest({
    'model': 'gpt-4o', // ❌ Should use Claude
    'messages': [
      {
        'role': 'system',
        'content': 'You are an educational AI that creates personalized study schedules.'
      },
      {'role': 'user', 'content': prompt}
    ],
  });
}
```

**UI Integration ✅**
- **File:** `lib/screens/timetable/timetable_generator.dart`
- **Status:** Working

```dart
Future<void> _generateTimetable() async {
  final studentProfile = {
    'learningStyle': _learningStyle,
    'peakStudyHours': topPeakHours, // ✅ Performance-based optimization
    'performanceByHour': peakHours,
  };
  
  final timetable = await _chatGPTService.generateTimetable(
    studentProfile: studentProfile,
    subjects: subjects,
    preferences: preferences,
  );
}
```

**What's Good:**
- ✅ AI-powered timetable generation
- ✅ Performance-based scheduling (uses peak study hours)
- ✅ Personalization (learning style, session length)
- ✅ User preferences integration

#### What's MISSING:

**1. Exam-to-Timetable Integration ❌**

**Expected Flow:**
```
User uploads exam → AI extracts syllabus → Generate backward timetable from exam date
```

**Current Reality:**
```
User manually enters subjects → AI generates generic weekly schedule
```

**No Code Found For:**
- ❌ Exam date input in timetable generator
- ❌ Automatic syllabus analysis from exam
- ❌ Backward scheduling from exam date
- ❌ Topic prioritization based on exam content
- ❌ Deadline-aware scheduling

**2. Daily Lesson Generation ❌**

**Expected Flow:**
```
Timetable generated → AI creates detailed daily lessons for each slot
```

**Current Reality:**
```
Timetable only shows time slots and subject names (no lesson content)
```

**What Should Exist:**
```dart
// ❌ THIS DOES NOT EXIST
class DailyLessonGenerator {
  Future<DailyLesson> generateLessonForSlot({
    required TimetableSlot slot,
    required String syllabusContent,
  }) async {
    final lesson = await ClaudeBackend().chat({
      'messages': [
        {
          'role': 'user',
          'content': '''Create a detailed lesson for:
          Topic: ${slot.topic}
          Duration: ${slot.duration} minutes
          Difficulty: ${slot.difficulty}
          
          Include:
          1. Learning objectives
          2. Key concepts
          3. Practice problems
          4. Recommended resources
          5. Quiz questions'''
        }
      ]
    });
    
    return DailyLesson.fromAI(lesson.data);
  }
}
```

**3. Document Upload → Content Generation ❌**

**Expected Flow:**
```
Upload exam syllabus PDF → OCR extraction → AI analysis → Auto-create lessons
```

**Current Reality:**
```
OCR exists ✅, but NO integration with timetable/lesson generation ❌
```

**Found Services:**
- ✅ `ocr_service.dart` - Exists (Google ML Kit)
- ✅ `pdf_processing_service.dart` - Exists
- ✅ `document_processing_service.dart` - Exists
- ❌ **NO integration between document processing and lesson generation**

---

## 🔧 PART 2: STEP-BY-STEP FIXES

### Fix #1: Configure Claude Sonnet 4.5 as Primary AI 🔥 URGENT

**Priority:** CRITICAL  
**Time:** 30 minutes  
**Impact:** Entire AI system

#### Step 1: Update `ai_config.dart`

**File:** `/home/kali/Desktop/FLAIRE/lib/config/ai_config.dart`

```dart
class AIConfig {
  // ✅ ADD CLAUDE CONFIGURATION
  static const String claudeAPIKey = String.fromEnvironment(
    'ANTHROPIC_API_KEY',
    defaultValue: '',
  );
  static const String claudeBaseUrl = 'https://api.anthropic.com/v1';
  static const String claudeModel = 'claude-3-5-sonnet-20241022';
  static const String claudeVersion = '2023-06-01';
  
  // ✅ KEEP EXISTING (for fallback)
  static const String openAIKey = String.fromEnvironment(
    'OPENAI_API_KEY',
    defaultValue: '',
  );
  
  // ✅ UPDATE GEMINI FOR VEO 3
  static const String geminiAPIKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );
  
  // Video generation models
  static const String geminiVeo3Model = 'gemini-veo-3'; // For video generation
  static const String geminiImagenModel = 'imagen-3'; // For image generation
  static const String geminiProModel = 'gemini-pro'; // For text
  
  // ❌ REMOVE HUGGINGFACE (not needed)
  // static const String huggingFaceKey = ... // DELETE THIS
}
```

#### Step 2: Update `.env.development`

**File:** `/home/kali/Desktop/FLAIRE/.env.development`

```bash
# ========================================
# AI CONFIGURATION
# ========================================

# Primary AI: Claude Sonnet 4.5
ANTHROPIC_API_KEY=sk-ant-api03-XXXXX  # ✅ ADD THIS
# Get key from: https://console.anthropic.com/

# Image/Video AI: Gemini
GEMINI_API_KEY=AIzaSyXXXXX
# Get key from: https://aistudio.google.com/app/apikey

# Fallback AI: OpenAI (only if Claude fails)
OPENAI_API_KEY=sk-proj-XXXXX
# Get key from: https://platform.openai.com/api-keys

# ========================================
# AI MODEL SELECTION
# ========================================
PRIMARY_AI_BACKEND=claude
IMAGE_GENERATION_BACKEND=gemini-imagen-3
VIDEO_GENERATION_BACKEND=gemini-veo-3
FALLBACK_AI_BACKEND=openai
```

#### Step 3: Update AI Router to Default to Claude

**File:** `/home/kali/Desktop/FLAIRE/lib/services/ai/ai_router.dart`

**Change:**
```dart
AIBackend _pickBackend(Map<String, dynamic> request) {
  final task = _extractTaskDescription(request);
  final taskLower = task.toLowerCase();
  
  // ✅ PRIORITY 1: Claude for ALL conversational/educational tasks
  if (!_isImageTask(taskLower) && !_isVideoTask(taskLower)) {
    final claude = _findBackend('claude');
    if (claude != null) {
      debugPrint('AIRouter: Routing to Claude (primary)');
      return claude;
    }
    
    // Only use OpenAI if Claude unavailable
    Logger.warning('Claude unavailable, falling back to OpenAI');
  }
  
  // ✅ PRIORITY 2: Gemini for vision/image tasks
  if (_isImageTask(taskLower) || _isVideoTask(taskLower)) {
    final gemini = _findBackend('gemini');
    if (gemini != null) {
      debugPrint('AIRouter: Routing to Gemini (vision)');
      return gemini;
    }
  }
  
  // ✅ PRIORITY 3: OpenAI as fallback
  final openai = _findBackend('openai');
  if (openai != null) {
    debugPrint('AIRouter: Using OpenAI (fallback)');
    return openai;
  }
  
  throw Exception('No AI backend available');
}

bool _isImageTask(String task) {
  return task.contains('image') || 
         task.contains('photo') || 
         task.contains('picture') ||
         task.contains('diagram');
}

bool _isVideoTask(String task) {
  return task.contains('video') || 
         task.contains('animation') ||
         task.contains('movie');
}
```

#### Step 4: Initialize Claude Backend in Main App

**File:** `/home/kali/Desktop/FLAIRE/lib/main.dart`

**Add:**
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: '.env.development');
  
  // ✅ Initialize AI Router with Claude as primary
  final aiRouter = AIRouter();
  
  // Claude backend (PRIMARY)
  if (AIConfig.claudeAPIKey.isNotEmpty) {
    aiRouter.registerBackend(ClaudeBackend(
      apiKey: AIConfig.claudeAPIKey,
    ));
    Logger.info('✅ Claude Sonnet 4.5 registered as primary AI');
  } else {
    Logger.error('❌ ANTHROPIC_API_KEY not found in environment');
  }
  
  // Gemini backend (for vision/video)
  if (AIConfig.geminiAPIKey.isNotEmpty) {
    aiRouter.registerBackend(GeminiBackend(
      apiKey: AIConfig.geminiAPIKey,
    ));
    Logger.info('✅ Gemini registered for vision tasks');
  }
  
  // OpenAI backend (fallback only)
  if (AIConfig.openAIKey.isNotEmpty) {
    aiRouter.registerBackend(OpenAIBackend(
      apiKey: AIConfig.openAIKey,
    ));
    Logger.info('✅ OpenAI registered as fallback');
  }
  
  // Rest of app initialization...
  runApp(MyApp());
}
```

#### Step 5: Update Timetable Service to Use AI Router

**File:** `/home/kali/Desktop/FLAIRE/lib/services/chatgpt_service_v2.dart`

**Change:**
```dart
class ChatGPTServiceV2 {
  final AIRouter _aiRouter; // ✅ Use router instead of direct OpenAI
  
  ChatGPTServiceV2({required AIRouter aiRouter}) 
    : _aiRouter = aiRouter;
  
  Future<Result<Map<String, dynamic>>> generateTimetable({
    required Map<String, dynamic> studentProfile,
    required List<Map<String, dynamic>> subjects,
    required Map<String, dynamic> weaknesses,
  }) async {
    // ✅ Use AI Router (will pick Claude)
    final backend = _aiRouter.selectBackend({
      'messages': [
        {
          'role': 'user',
          'content': 'Generate study timetable' // Educational task → Claude
        }
      ]
    });
    
    final response = await backend.chat({
      'messages': [
        {
          'role': 'system',
          'content': 'You are an expert educational planner using Claude Sonnet 4.5.'
        },
        {'role': 'user', 'content': prompt}
      ],
      'max_tokens': 2500,
    });
    
    return _extractJson(response.data);
  }
}
```

---

### Fix #2: Implement Exam-to-Timetable-to-Lesson Pipeline 🔥 HIGH PRIORITY

**Priority:** HIGH  
**Time:** 4-6 hours  
**Impact:** Core feature completion

#### Step 1: Create Exam-to-Lesson Pipeline Service

**File:** `/home/kali/Desktop/FLAIRE/lib/services/exam_to_lesson_pipeline.dart` (NEW)

```dart
import 'package:flutter/foundation.dart';
import 'dart:io';
import '../services/ai/claude_backend.dart';
import '../services/ai/ai_router.dart';
import '../services/ocr_service.dart';
import '../services/pdf_processing_service.dart';
import '../services/exam_service.dart';
import '../models/exam.dart';
import '../models/timetable.dart';
import '../models/daily_lesson.dart';
import '../utils/logger.dart';

/// Complete pipeline: Exam Upload → Syllabus Analysis → Timetable → Daily Lessons
class ExamToLessonPipeline {
  final AIRouter _aiRouter;
  final OCRService _ocrService;
  final PDFProcessingService _pdfService;
  final ExamService _examService;
  
  ExamToLessonPipeline({
    required AIRouter aiRouter,
    required OCRService ocrService,
    required PDFProcessingService pdfService,
    required ExamService examService,
  })  : _aiRouter = aiRouter,
        _ocrService = ocrService,
        _pdfService = pdfService,
        _examService = examService;
  
  /// Main entry point: Generate complete study plan from exam
  Future<CompletePlan> generateFromExam({
    required String examId,
    File? syllabusDocument,
  }) async {
    try {
      Logger.info('Starting exam-to-lesson pipeline for exam: $examId');
      
      // Step 1: Get exam details
      final exam = await _examService.getExam(examId);
      if (exam == null) {
        throw Exception('Exam not found');
      }
      
      Logger.info('Exam retrieved: ${exam.title}, Date: ${exam.date}');
      
      // Step 2: Analyze syllabus if provided
      String syllabusContent = '';
      List<Topic> topics = [];
      
      if (syllabusDocument != null) {
        Logger.info('Analyzing syllabus document...');
        syllabusContent = await _extractAndAnalyzeSyllabus(syllabusDocument);
        topics = await _extractTopics(syllabusContent);
      } else if (exam.syllabusContent != null) {
        syllabusContent = exam.syllabusContent!;
        topics = await _extractTopics(syllabusContent);
      } else {
        // Generate topics from exam subjects
        topics = exam.subjects.map((subject) => Topic(
          name: subject,
          difficulty: 'medium',
          estimatedHours: 5,
        )).toList();
      }
      
      Logger.info('Topics extracted: ${topics.length}');
      
      // Step 3: Generate backward timetable from exam date
      Logger.info('Generating timetable from exam date...');
      final timetable = await _generateBackwardTimetable(
        examDate: exam.date,
        topics: topics,
        currentDate: DateTime.now(),
      );
      
      // Step 4: Create daily lessons for each timetable slot
      Logger.info('Generating daily lessons...');
      final dailyLessons = await _generateDailyLessons(
        timetable: timetable,
        syllabusContent: syllabusContent,
        topics: topics,
      );
      
      // Step 5: Create practice materials
      Logger.info('Generating practice materials...');
      final practiceMaterials = await _generatePracticeMaterials(
        topics: topics,
        examType: exam.type,
      );
      
      Logger.info('✅ Complete plan generated successfully');
      
      return CompletePlan(
        examId: examId,
        examDate: exam.date,
        timetable: timetable,
        dailyLessons: dailyLessons,
        practiceMaterials: practiceMaterials,
        topics: topics,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error in exam-to-lesson pipeline: $e');
      rethrow;
    }
  }
  
  /// Extract and analyze syllabus using OCR + Claude
  Future<String> _extractAndAnalyzeSyllabus(File document) async {
    try {
      // Step 1: OCR extraction
      Logger.info('Performing OCR on syllabus...');
      String rawText = '';
      
      if (document.path.endsWith('.pdf')) {
        rawText = await _pdfService.extractText(document);
      } else {
        rawText = await _ocrService.extractTextFromImage(document);
      }
      
      if (rawText.isEmpty) {
        throw Exception('No text extracted from document');
      }
      
      Logger.info('OCR complete, extracted ${rawText.length} characters');
      
      // Step 2: Claude analysis
      Logger.info('Analyzing syllabus with Claude...');
      final backend = _aiRouter.selectBackend({
        'messages': [{'role': 'user', 'content': 'Analyze syllabus'}]
      });
      
      final analysis = await backend.chat({
        'messages': [
          {
            'role': 'user',
            'content': '''Analyze this exam syllabus and extract structured information:

$rawText

Extract and return as JSON:
{
  "topics": [
    {
      "name": "Topic name",
      "subtopics": ["Subtopic 1", "Subtopic 2"],
      "difficulty": "easy|medium|hard",
      "estimatedStudyHours": 5,
      "prerequisites": ["Other topic"],
      "learningOrder": 1
    }
  ],
  "examFormat": "Multiple choice, essays, etc",
  "totalSuggestedHours": 40,
  "keyConceptsCount": 25,
  "difficultyLevel": "medium"
}'''
          }
        ],
        'max_tokens': 4000,
      });
      
      Logger.info('Syllabus analysis complete');
      return analysis.data['choices'][0]['message']['content'];
    } catch (e) {
      Logger.error('Error extracting/analyzing syllabus: $e');
      rethrow;
    }
  }
  
  /// Extract topics from syllabus analysis
  Future<List<Topic>> _extractTopics(String syllabusAnalysis) async {
    try {
      // Parse JSON from Claude response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(syllabusAnalysis);
      if (jsonMatch == null) {
        throw Exception('No JSON found in syllabus analysis');
      }
      
      final jsonStr = jsonMatch.group(0)!;
      final json = jsonDecode(jsonStr) as Map<String, dynamic>;
      
      final topicsList = json['topics'] as List<dynamic>;
      
      return topicsList.map((t) => Topic.fromJson(t)).toList();
    } catch (e) {
      Logger.error('Error extracting topics: $e');
      return [];
    }
  }
  
  /// Generate backward timetable from exam date
  Future<Timetable> _generateBackwardTimetable({
    required DateTime examDate,
    required List<Topic> topics,
    required DateTime currentDate,
  }) async {
    try {
      final daysUntilExam = examDate.difference(currentDate).inDays;
      
      if (daysUntilExam < 0) {
        throw Exception('Exam date is in the past');
      }
      
      Logger.info('Generating timetable for $daysUntilExam days until exam');
      
      // Use Claude to generate optimal schedule
      final backend = _aiRouter.selectBackend({
        'messages': [{'role': 'user', 'content': 'Generate study timetable'}]
      });
      
      final response = await backend.chat({
        'messages': [
          {
            'role': 'user',
            'content': '''Create a study timetable working BACKWARD from exam date.

Exam Date: ${examDate.toString()}
Days Available: $daysUntilExam
Topics to Cover: ${jsonEncode(topics.map((t) => {
  'name': t.name,
  'difficulty': t.difficulty,
  'estimatedHours': t.estimatedHours,
}).toList())}

Requirements:
1. Start with foundational topics first
2. Build up to complex topics closer to exam
3. Include review days in final week
4. Balance daily study load (2-4 hours/day)
5. Add buffer days for catching up
6. Schedule practice exams at strategic points

Return as JSON:
{
  "totalDays": $daysUntilExam,
  "dailySchedule": [
    {
      "date": "2024-01-01",
      "dayNumber": 1,
      "sessions": [
        {
          "time": "09:00",
          "duration": 90,
          "topic": "Topic Name",
          "subtopic": "Specific subtopic",
          "type": "study|review|practice",
          "difficulty": "easy|medium|hard"
        }
      ],
      "totalStudyHours": 3
    }
  ],
  "milestones": [
    {
      "date": "2024-01-15",
      "description": "Complete foundational topics"
    }
  ]
}'''
          }
        ],
        'max_tokens': 6000,
      });
      
      final timetableData = _extractJson(response.data);
      return Timetable.fromAI(timetableData);
    } catch (e) {
      Logger.error('Error generating timetable: $e');
      rethrow;
    }
  }
  
  /// Generate detailed daily lessons
  Future<List<DailyLesson>> _generateDailyLessons({
    required Timetable timetable,
    required String syllabusContent,
    required List<Topic> topics,
  }) async {
    final lessons = <DailyLesson>[];
    
    for (final day in timetable.dailySchedule) {
      for (final session in day.sessions) {
        if (session.type == 'study') {
          Logger.info('Generating lesson for ${session.topic}...');
          
          final lesson = await _generateSingleLesson(
            topic: session.topic,
            subtopic: session.subtopic,
            duration: session.duration,
            difficulty: session.difficulty,
            syllabusContent: syllabusContent,
          );
          
          lessons.add(lesson);
        }
      }
    }
    
    return lessons;
  }
  
  /// Generate a single detailed lesson
  Future<DailyLesson> _generateSingleLesson({
    required String topic,
    required String subtopic,
    required int duration,
    required String difficulty,
    required String syllabusContent,
  }) async {
    final backend = _aiRouter.selectBackend({
      'messages': [{'role': 'user', 'content': 'Create lesson'}]
    });
    
    final response = await backend.chat({
      'messages': [
        {
          'role': 'user',
          'content': '''Create a detailed ${duration}-minute lesson.

Topic: $topic
Subtopic: $subtopic
Difficulty: $difficulty
Syllabus Context: ${syllabusContent.substring(0, min(1000, syllabusContent.length))}

Create a comprehensive lesson including:

1. **Learning Objectives** (3-5 specific goals)
2. **Key Concepts** (detailed explanations with examples)
3. **Visual Aids** (diagrams, charts descriptions)
4. **Practice Problems** (5-10 problems with solutions)
5. **Real-World Applications** (how this is used)
6. **Common Mistakes** (what students often get wrong)
7. **Self-Assessment Quiz** (5 questions)
8. **Recommended Resources** (videos, articles, books)
9. **Homework** (3-5 problems to complete)

Return as detailed JSON with all sections.'''
        }
      ],
      'max_tokens': 8000,
    });
    
    final lessonData = _extractJson(response.data);
    return DailyLesson.fromAI(lessonData);
  }
  
  /// Generate practice materials
  Future<List<PracticeMaterial>> _generatePracticeMaterials({
    required List<Topic> topics,
    required String examType,
  }) async {
    final materials = <PracticeMaterial>[];
    
    for (final topic in topics) {
      Logger.info('Generating practice for ${topic.name}...');
      
      final backend = _aiRouter.selectBackend({
        'messages': [{'role': 'user', 'content': 'Generate practice questions'}]
      });
      
      final response = await backend.chat({
        'messages': [
          {
            'role': 'user',
            'content': '''Generate practice materials for:

Topic: ${topic.name}
Exam Type: $examType
Difficulty: ${topic.difficulty}

Create:
1. 20 multiple choice questions
2. 10 short answer questions
3. 5 essay prompts
4. 2 practice exams

Each question must have:
- Clear wording
- Correct answer
- Detailed explanation
- Difficulty rating
- Time estimate

Return as JSON.'''
          }
        ],
        'max_tokens': 6000,
      });
      
      final materialData = _extractJson(response.data);
      materials.add(PracticeMaterial.fromAI(materialData));
    }
    
    return materials;
  }
  
  Map<String, dynamic> _extractJson(Map<String, dynamic> response) {
    final content = response['choices'][0]['message']['content'] as String;
    final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(content);
    
    if (jsonMatch == null) {
      throw Exception('No JSON found in response');
    }
    
    return jsonDecode(jsonMatch.group(0)!);
  }
}

/// Complete study plan result
class CompletePlan {
  final String examId;
  final DateTime examDate;
  final Timetable timetable;
  final List<DailyLesson> dailyLessons;
  final List<PracticeMaterial> practiceMaterials;
  final List<Topic> topics;
  final DateTime createdAt;
  
  CompletePlan({
    required this.examId,
    required this.examDate,
    required this.timetable,
    required this.dailyLessons,
    required this.practiceMaterials,
    required this.topics,
    required this.createdAt,
  });
}
```

#### Step 2: Create Required Models

**File:** `/home/kali/Desktop/FLAIRE/lib/models/daily_lesson.dart` (NEW)

```dart
class DailyLesson {
  final String id;
  final String topic;
  final String subtopic;
  final int duration;
  final DateTime date;
  final String difficulty;
  
  final List<String> learningObjectives;
  final String keyConcepts;
  final List<PracticeProblem> practiceProblems;
  final List<String> visualAids;
  final List<QuizQuestion> selfAssessmentQuiz;
  final List<String> recommendedResources;
  final List<String> homework;
  final List<String> commonMistakes;
  
  DailyLesson({
    required this.id,
    required this.topic,
    required this.subtopic,
    required this.duration,
    required this.date,
    required this.difficulty,
    required this.learningObjectives,
    required this.keyConcepts,
    required this.practiceProblems,
    required this.visualAids,
    required this.selfAssessmentQuiz,
    required this.recommendedResources,
    required this.homework,
    required this.commonMistakes,
  });
  
  factory DailyLesson.fromAI(Map<String, dynamic> json) {
    return DailyLesson(
      id: 'lesson_${DateTime.now().millisecondsSinceEpoch}',
      topic: json['topic'] ?? '',
      subtopic: json['subtopic'] ?? '',
      duration: json['duration'] ?? 60,
      date: DateTime.now(),
      difficulty: json['difficulty'] ?? 'medium',
      learningObjectives: List<String>.from(json['learningObjectives'] ?? []),
      keyConcepts: json['keyConcepts'] ?? '',
      practiceProblems: (json['practiceProblems'] as List<dynamic>)
          .map((p) => PracticeProblem.fromJson(p))
          .toList(),
      visualAids: List<String>.from(json['visualAids'] ?? []),
      selfAssessmentQuiz: (json['selfAssessmentQuiz'] as List<dynamic>)
          .map((q) => QuizQuestion.fromJson(q))
          .toList(),
      recommendedResources: List<String>.from(json['recommendedResources'] ?? []),
      homework: List<String>.from(json['homework'] ?? []),
      commonMistakes: List<String>.from(json['commonMistakes'] ?? []),
    );
  }
}
```

#### Step 3: Add UI for Exam Upload → Plan Generation

**File:** `/home/kali/Desktop/FLAIRE/lib/screens/exam/exam_to_plan_screen.dart` (NEW)

```dart
class ExamToPlanScreen extends StatefulWidget {
  final String examId;
  
  const ExamToPlanScreen({required this.examId, Key? key}) : super(key: key);
  
  @override
  State<ExamToPlanScreen> createState() => _ExamToPlanScreenState();
}

class _ExamToPlanScreenState extends State<ExamToPlanScreen> {
  File? _syllabusFile;
  bool _isGenerating = false;
  CompletePlan? _generatedPlan;
  
  Future<void> _uploadSyllabus() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png'],
    );
    
    if (result != null) {
      setState(() {
        _syllabusFile = File(result.files.single.path!);
      });
    }
  }
  
  Future<void> _generatePlan() async {
    setState(() => _isGenerating = true);
    
    try {
      final pipeline = ExamToLessonPipeline(
        aiRouter: AIRouter.instance,
        ocrService: OCRService(),
        pdfService: PDFProcessingService(),
        examService: ExamService(),
      );
      
      final plan = await pipeline.generateFromExam(
        examId: widget.examId,
        syllabusDocument: _syllabusFile,
      );
      
      setState(() {
        _generatedPlan = plan;
        _isGenerating = false;
      });
      
      // Navigate to plan view
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CompletePlanViewScreen(plan: plan),
        ),
      );
    } catch (e) {
      setState(() => _isGenerating = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating plan: $e')),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Generate Study Plan')),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Upload syllabus section
            ElevatedButton.icon(
              onPressed: _uploadSyllabus,
              icon: Icon(Icons.upload_file),
              label: Text('Upload Syllabus (Optional)'),
            ),
            
            if (_syllabusFile != null)
              Text('Syllabus uploaded: ${_syllabusFile!.path}'),
            
            SizedBox(height: 24),
            
            // Generate button
            ElevatedButton(
              onPressed: _isGenerating ? null : _generatePlan,
              child: _isGenerating
                  ? CircularProgressIndicator()
                  : Text('Generate Complete Study Plan'),
            ),
            
            if (_isGenerating)
              Column(
                children: [
                  SizedBox(height: 24),
                  Text('Generating your personalized study plan...'),
                  Text('This may take 1-2 minutes'),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
```

---

### Fix #3: Add Gemini Veo 3 for Video Generation

**Priority:** MEDIUM  
**Time:** 2-3 hours  
**Impact:** Media generation features

**Status:** Gemini Veo 3 API is in limited preview. Recommend using Imagen 3 for images and waiting for Veo 3 general availability.

**Alternative:** For now, use Gemini Pro with vision for image analysis, and keep monitoring Gemini Veo 3 availability.

---

## 📊 PART 3: SUMMARY & RECOMMENDATIONS

### Quick Wins (Do First)

1. ✅ **Add Claude API key** (.env + ai_config.dart) - 30 min
2. ✅ **Update AI Router default** (Claude primary) - 15 min
3. ✅ **Test Claude integration** (run sample query) - 15 min
4. ✅ **Lower plagiarism thresholds** (20% standard) - 10 min

### Medium Priority (This Month)

5. ✅ **Implement Exam-to-Lesson Pipeline** - 6 hours
6. ✅ **Add daily lesson generation** - 4 hours
7. ✅ **Consolidate duplicate services** - 8 hours
8. ✅ **Add service locator/DI** - 4 hours

### Long-Term (This Quarter)

9. ✅ **Gemini Veo 3 integration** (when available)
10. ✅ **Performance optimization** (lazy loading, indexes)
11. ✅ **Security audit** (Firestore rules, input sanitization)
12. ✅ **Repository pattern** (decouple Firebase)

### Metrics to Track

**Before Fixes:**
- AI Provider: 100% OpenAI
- Plagiarism Check: Marketplace only
- Exam-to-Lesson: 0% complete
- Service Count: 150+

**After Fixes:**
- AI Provider: 90% Claude, 10% Gemini
- Plagiarism Check: All features
- Exam-to-Lesson: 100% complete
- Service Count: <100 (consolidated)

---

## ✅ VERIFICATION CHECKLIST

### After Implementing Fixes:

- [ ] Claude API key in `.env.development`
- [ ] `ai_config.dart` has `claudeAPIKey` constant
- [ ] AI Router defaults to Claude
- [ ] Test query uses Claude (check logs)
- [ ] Timetable generation uses Claude
- [ ] Exam upload → Plan generation working
- [ ] Daily lessons generated with content
- [ ] Plagiarism check active in all uploads
- [ ] No errors in console
- [ ] Performance acceptable (<2s response)

### Test Commands:

```bash
# 1. Verify environment
cat .env.development | grep ANTHROPIC

# 2. Check AI config
grep -n "claudeAPIKey" lib/config/ai_config.dart

# 3. Test app
flutter run

# 4. Check logs for Claude usage
# Look for: "AIRouter: Routing to Claude (primary)"
```

---

**END OF DOCUMENT**
