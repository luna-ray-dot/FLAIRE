import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/ai_config.dart';
import '../../utils/error_handler.dart';

/// Claude Sonnet 4.5 Service - Primary AI Core for FLAIRE
///
/// Handles:
/// - Chat conversations with streaming support
/// - Document analysis and course generation
/// - Exam question generation
/// - Daily lesson planning
/// - Timetable generation
/// - Educational content creation
///
/// Claude Sonnet 4.5 is optimized for:
/// - Complex reasoning and problem-solving
/// - Educational content generation
/// - Long-form content analysis
/// - Nuanced tutoring interactions
class ClaudeService {
  final http.Client _client;

  ClaudeService({
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Chat with Claude Sonnet 4.5
  ///
  /// Returns AI-generated response as plain text
  Future<String> chat(
    String message, {
    String? context,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = 4096,
  }) async {
    try {
      final messages = <Map<String, String>>[];

      if (context != null && context.isNotEmpty) {
        messages.add({
          'role': 'user',
          'content': context,
        });
        messages.add({
          'role': 'assistant',
          'content': 'I understand the context. How can I help?',
        });
      }

      messages.add({
        'role': 'user',
        'content': message,
      });

      final response = await _makeRequest(
        messages: messages,
        systemPrompt: systemPrompt,
        temperature: temperature,
        maxTokens: maxTokens,
      );

      return _extractContent(response);
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      rethrow;
    }
  }

  /// Stream chat responses for long-form content
  ///
  /// Returns a stream of text chunks as they're generated
  Stream<String> chatStream(
    String message, {
    String? context,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = 4096,
  }) async* {
    try {
      final messages = <Map<String, String>>[];

      if (context != null && context.isNotEmpty) {
        messages.add({
          'role': 'user',
          'content': context,
        });
        messages.add({
          'role': 'assistant',
          'content': 'I understand the context. How can I help?',
        });
      }

      messages.add({
        'role': 'user',
        'content': message,
      });

      final request = http.Request(
        'POST',
        Uri.parse('${AIConfig.claudeBaseUrl}/messages'),
      );

      request.headers.addAll({
        'x-api-key': AIConfig.claudeAPIKey,
        'anthropic-version': AIConfig.claudeVersion,
        'content-type': 'application/json',
      });

      request.body = jsonEncode({
        'model': AIConfig.claudeModel,
        'max_tokens': maxTokens,
        'temperature': temperature,
        'messages': messages,
        if (systemPrompt != null) 'system': systemPrompt,
        'stream': true,
      });

      final streamedResponse = await _client.send(request);

      if (streamedResponse.statusCode != 200) {
        throw ClaudeException(
          'API request failed with status ${streamedResponse.statusCode}',
        );
      }

      await for (final chunk
          in streamedResponse.stream.transform(utf8.decoder)) {
        final lines = chunk.split('\n');
        for (final line in lines) {
          if (line.startsWith('data: ')) {
            final data = line.substring(6);
            if (data == '[DONE]') continue;

            try {
              final json = jsonDecode(data);
              if (json['type'] == 'content_block_delta') {
                final delta = json['delta'];
                if (delta['type'] == 'text_delta') {
                  yield delta['text'] as String;
                }
              }
            } catch (e) {
              // Skip malformed JSON
              continue;
            }
          }
        }
      }
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      rethrow;
    }
  }

  /// Analyze a document and extract structured educational content
  ///
  /// Returns a map containing course structure, chapters, objectives, etc.
  Future<Map<String, dynamic>> analyzeDocument({
    required String extractedText,
    required String fileName,
  }) async {
    final systemPrompt = '''You are an expert educational content analyzer. 
Your task is to analyze educational documents and create structured learning content.
Always respond with valid JSON only, no additional text.''';

    final prompt =
        '''Analyze this educational document and extract structured information.

Document Name: $fileName

Content:
$extractedText

Create a comprehensive course structure with the following JSON format:
{
  "title": "Clear, concise course title",
  "description": "Brief 2-3 sentence description of the course",
  "subject": "Primary subject area (e.g., Mathematics, Physics, Computer Science)",
  "difficulty": "beginner|intermediate|advanced",
  "estimatedHours": <total estimated hours to complete>,
  "chapters": [
    {
      "id": 1,
      "title": "Chapter title",
      "topics": ["topic1", "topic2", "topic3"],
      "learningObjectives": ["objective1", "objective2"],
      "estimatedHours": <hours for this chapter>
    }
  ],
  "learningObjectives": ["main objective 1", "main objective 2", "main objective 3"],
  "prerequisites": ["prerequisite 1", "prerequisite 2"],
  "keyTopics": ["key topic 1", "key topic 2"]
}

Important:
1. Make the course structure logical and pedagogically sound
2. Break content into 5-10 digestible chapters
3. Each chapter should have 3-5 topics
4. Learning objectives should be specific and measurable
5. Estimate realistic study hours
6. Respond with ONLY the JSON object, no additional text''';

    try {
      final response = await chat(
        prompt,
        systemPrompt: systemPrompt,
        temperature: 0.3, // Lower temperature for structured output
        maxTokens: 8000,
      );

      // Extract JSON from response (handle potential markdown formatting)
      String jsonString = response.trim();
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      }
      if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      return jsonDecode(jsonString);
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);

      // Return a default structure if parsing fails
      return {
        'title': fileName.replaceAll('.pdf', ''),
        'description': 'Course generated from $fileName',
        'subject': 'General',
        'difficulty': 'intermediate',
        'estimatedHours': 40,
        'chapters': [],
        'learningObjectives': [],
        'prerequisites': [],
        'keyTopics': [],
      };
    }
  }

  /// Generate exam questions from source text
  ///
  /// Returns a list of well-structured multiple-choice questions
  Future<List<Map<String, dynamic>>> generateQuestions({
    required String text,
    required int count,
    required String difficulty,
    required String subject,
  }) async {
    final systemPrompt = '''You are an expert educational assessment creator.
Generate high-quality, pedagogically sound exam questions.
Always respond with valid JSON only, no additional text.''';

    final prompt =
        '''Generate exactly $count multiple-choice questions from the following text.

Subject: $subject
Difficulty Level: $difficulty
Source Text:
$text

For each question, create a JSON object with this structure:
{
  "id": "unique_id",
  "question": "Clear, unambiguous question text",
  "options": ["Option A", "Option B", "Option C", "Option D"],
  "correctAnswer": "The exact text of the correct option",
  "explanation": "Detailed explanation of why this answer is correct",
  "difficulty": "$difficulty",
  "hint": "Optional hint to help students (can be null)",
  "topic": "Specific topic this question tests"
}

Requirements:
1. Questions should test understanding, not just memorization
2. All options should be plausible to someone who doesn't know the answer
3. Explanations should be educational and clear
4. Distribute difficulty appropriately
5. Cover different aspects of the topic
6. Make questions clear and unambiguous

Respond with a JSON array of $count question objects, nothing else:
[
  { question object 1 },
  { question object 2 },
  ...
]''';

    try {
      final response = await chat(
        prompt,
        systemPrompt: systemPrompt,
        temperature: 0.4, // Slightly creative but still structured
        maxTokens: count * 400, // ~400 tokens per question
      );

      // Extract JSON from response
      String jsonString = response.trim();
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      }
      if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      final parsed = jsonDecode(jsonString);

      if (parsed is List) {
        return List<Map<String, dynamic>>.from(parsed);
      } else {
        throw FormatException('Expected JSON array of questions');
      }
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      return [];
    }
  }

  /// Generate a detailed daily lesson plan
  ///
  /// Returns a structured lesson plan with objectives, content, and activities
  Future<Map<String, dynamic>> generateDailyLesson({
    required String subject,
    required String topic,
    required int durationMinutes,
    required String difficulty,
  }) async {
    final systemPrompt =
        '''You are an expert curriculum designer and educational planner.
Create engaging, pedagogically sound lesson plans that promote active learning.
Always respond with valid JSON only, no additional text.''';

    final prompt = '''Create a detailed $durationMinutes-minute lesson plan.

Subject: $subject
Topic: $topic
Difficulty Level: $difficulty
Duration: $durationMinutes minutes

Structure the lesson with these sections:

{
  "title": "Engaging lesson title",
  "subject": "$subject",
  "topic": "$topic",
  "duration": $durationMinutes,
  "difficulty": "$difficulty",
  "learningObjectives": [
    "Specific, measurable objective 1",
    "Specific, measurable objective 2",
    "Specific, measurable objective 3"
  ],
  "materials": ["Material 1", "Material 2"],
  "phases": [
    {
      "name": "Introduction",
      "duration": 5,
      "activities": ["Activity description"],
      "teachingPoints": ["Key point to cover"]
    },
    {
      "name": "Main Content",
      "duration": ${durationMinutes - 15},
      "activities": ["Activity 1", "Activity 2"],
      "concepts": [
        {
          "name": "Concept name",
          "explanation": "Clear explanation",
          "example": "Concrete example",
          "visualAid": "Suggested diagram/visual"
        }
      ],
      "teachingPoints": ["Point 1", "Point 2"]
    },
    {
      "name": "Practice",
      "duration": 5,
      "activities": ["Practice activity"],
      "questions": [
        {
          "question": "Question text",
          "type": "multiple_choice|short_answer|problem_solving",
          "difficulty": "easy|medium|hard"
        }
      ]
    },
    {
      "name": "Summary",
      "duration": 5,
      "activities": ["Wrap-up activity"],
      "keyTakeaways": ["Takeaway 1", "Takeaway 2"]
    }
  ],
  "homework": ["Assignment 1", "Assignment 2"],
  "furtherReading": ["Resource 1", "Resource 2"],
  "assessment": "How to check understanding"
}

Make the lesson engaging, interactive, and appropriate for the difficulty level.
Respond with ONLY the JSON object.''';

    try {
      final response = await chat(
        prompt,
        systemPrompt: systemPrompt,
        temperature: 0.5,
        maxTokens: 6000,
      );

      // Extract JSON
      String jsonString = response.trim();
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      }
      if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      return jsonDecode(jsonString);
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);

      // Return a basic structure if parsing fails
      return {
        'title': '$topic - $subject',
        'subject': subject,
        'topic': topic,
        'duration': durationMinutes,
        'difficulty': difficulty,
        'learningObjectives': [],
        'materials': [],
        'phases': [],
        'homework': [],
        'furtherReading': [],
        'assessment': 'Review student understanding through discussion',
      };
    }
  }

  /// Make HTTP request to Claude API
  Future<Map<String, dynamic>> _makeRequest({
    required List<Map<String, String>> messages,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = 4096,
  }) async {
    final response = await _client.post(
      Uri.parse('${AIConfig.claudeBaseUrl}/messages'),
      headers: {
        'x-api-key': AIConfig.claudeAPIKey,
        'anthropic-version': AIConfig.claudeVersion,
        'content-type': 'application/json',
      },
      body: jsonEncode({
        'model': AIConfig.claudeModel,
        'max_tokens': maxTokens,
        'temperature': temperature,
        'messages': messages,
        if (systemPrompt != null) 'system': systemPrompt,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw ClaudeException(
        error['error']['message'] ?? 'Unknown error occurred',
        statusCode: response.statusCode,
      );
    }
  }

  /// Extract text content from Claude API response
  String _extractContent(Map<String, dynamic> response) {
    final content = response['content'] as List<dynamic>;
    final textBlocks = content.where((block) => block['type'] == 'text');

    if (textBlocks.isEmpty) {
      throw ClaudeException('No text content in response');
    }

    return textBlocks.map((block) => block['text']).join('\n');
  }

  /// Analyze onboarding responses and create personalized learning profile
  Future<Map<String, dynamic>> analyzeOnboardingResponses(
    Map<int, dynamic> answers,
  ) async {
    try {
      final prompt = '''
Analyze these student onboarding responses and create a personalized learning profile.

Student Responses:
${answers.entries.map((e) => 'Question ${e.key}: ${e.value}').join('\n')}

Create a comprehensive JSON learning profile with these exact fields:
{
  "focusDuration": <int - minutes the student can focus without interruption, based on their answer>,
  "learningStyle": "<string - one of: visual, auditory, reading, kinesthetic>",
  "preferredStudyTime": "<string - one of: morning, afternoon, evening, night>",
  "academicLevel": "<string - one of: high_school, undergraduate, graduate, doctoral, professional>",
  "goals": [<array of strings - their learning goals>],
  "studyPreferences": {
    "studyMode": "<string - solo, group, tutor, or mixed>",
    "reminderFrequency": "<string - daily, every_2_days, weekly, exam_only, none>",
    "difficultyHandling": "<string - their approach to difficult topics>",
    "motivations": [<array of strings - what motivates them>]
  },
  "optimalSessionLength": <int - recommended study session length in minutes based on focus duration>,
  "subjects": [<array of strings - subjects they are studying>]
}

Important:
- Return ONLY valid JSON, no markdown, no explanation
- Use exact field names as specified
- Derive optimalSessionLength from focusDuration (typically same or slightly less)
- Ensure all values match the specified types
- Include all fields in the response
''';

      final response = await chat(
        prompt,
        systemPrompt:
            'You are an educational psychologist creating personalized learning profiles. Return only valid JSON.',
        temperature: 0.3, // Lower temperature for more consistent formatting
        maxTokens: 2048,
      );

      // Clean response and parse JSON
      final cleanedResponse = response.trim();
      final jsonStart = cleanedResponse.indexOf('{');
      final jsonEnd = cleanedResponse.lastIndexOf('}');

      if (jsonStart == -1 || jsonEnd == -1) {
        throw ClaudeException('Invalid JSON response from Claude');
      }

      final jsonString = cleanedResponse.substring(jsonStart, jsonEnd + 1);
      final profileData = jsonDecode(jsonString) as Map<String, dynamic>;

      // Validate required fields
      final requiredFields = [
        'focusDuration',
        'learningStyle',
        'preferredStudyTime',
        'academicLevel',
        'goals',
        'studyPreferences',
        'optimalSessionLength',
        'subjects',
      ];

      for (final field in requiredFields) {
        if (!profileData.containsKey(field)) {
          throw ClaudeException('Missing required field: $field');
        }
      }

      return profileData;
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      rethrow;
    }
  }

  /// Analyze document structure and extract chapters/topics/subtopics
  Future<Map<String, dynamic>> analyzeDocumentStructure(
    String extractedText,
    String subjectName,
  ) async {
    try {
      // Limit text to first 10000 characters for analysis
      final textToAnalyze = extractedText.length > 10000
          ? extractedText.substring(0, 10000)
          : extractedText;

      final prompt = '''
Analyze this educational document and extract its complete structure.

Subject: $subjectName
Document Text:
$textToAnalyze

Extract the following information and return as valid JSON:
{
  "documentType": "<string - one of: textbook, notes, slides, reference, study_guide>",
  "chapters": [
    {
      "number": <int - chapter number>,
      "title": "<string - chapter title>",
      "topics": [
        {
          "title": "<string - topic name>",
          "subtopics": [<array of strings - subtopic names>]
        }
      ]
    }
  ],
  "keyConcepts": [<array of strings - main concepts covered in document>],
  "estimatedStudyHours": <int - realistic hours needed to master this material>
}

Important:
- Identify ALL chapters, topics, and subtopics
- Be thorough - extract every section and subsection
- keyConcepts should be the most important 10-20 concepts
- estimatedStudyHours should be realistic based on content depth
- Return ONLY valid JSON, no markdown, no explanation

If the document doesn't have clear chapters, create logical groupings based on content.
''';

      final response = await chat(
        prompt,
        systemPrompt:
            'You are an educational content analyzer. Extract document structure as accurate JSON.',
        temperature: 0.2, // Low temperature for consistent structured output
        maxTokens: 4096,
      );

      // Clean and parse JSON response
      final cleanedResponse = response.trim();
      final jsonStart = cleanedResponse.indexOf('{');
      final jsonEnd = cleanedResponse.lastIndexOf('}');

      if (jsonStart == -1 || jsonEnd == -1) {
        throw ClaudeException('Invalid JSON response from Claude');
      }

      final jsonString = cleanedResponse.substring(jsonStart, jsonEnd + 1);
      final structure = jsonDecode(jsonString) as Map<String, dynamic>;

      // Validate required fields
      final requiredFields = [
        'documentType',
        'chapters',
        'keyConcepts',
        'estimatedStudyHours'
      ];
      for (final field in requiredFields) {
        if (!structure.containsKey(field)) {
          throw ClaudeException('Missing required field: $field');
        }
      }

      return structure;
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      rethrow;
    }
  }

  /// Evaluate student's answer to a question
  ///
  /// Returns quality score (0-5) and detailed feedback
  ///
  /// [question] - The question that was asked
  /// [correctAnswer] - The correct/expected answer
  /// [studentAnswer] - The student's answer to evaluate
  /// [rubric] - Optional rubric for grading criteria
  ///
  /// Returns Map with 'quality' (int 0-5) and 'feedback' (string)
  /// Evaluate student answer with AI-powered grading
  ///
  /// Supports:
  /// - Short answer evaluation (basic)
  /// - Essay evaluation (comprehensive with rubric)
  /// - Grammar and structure checking
  /// - Detailed feedback with strengths and improvements
  /// - Partial credit calculation
  Future<Map<String, dynamic>> evaluateAnswer({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
    String? rubric,
    List<String>? keyPoints,
    int? maxPoints,
    bool checkGrammar = false,
    bool checkStructure = false,
    String questionType = 'short_answer',
  }) async {
    try {
      // Determine if this is an essay (longer answer requiring detailed evaluation)
      final isEssay = questionType == 'essay' ||
          studentAnswer.split(' ').length > 50 ||
          rubric != null;

      String prompt;

      if (isEssay) {
        // Comprehensive essay evaluation
        prompt = _buildEssayEvaluationPrompt(
          question: question,
          correctAnswer: correctAnswer,
          studentAnswer: studentAnswer,
          rubric: rubric,
          keyPoints: keyPoints,
          maxPoints: maxPoints,
          checkGrammar: checkGrammar,
          checkStructure: checkStructure,
        );
      } else {
        // Basic short answer evaluation
        prompt = _buildShortAnswerEvaluationPrompt(
          question: question,
          correctAnswer: correctAnswer,
          studentAnswer: studentAnswer,
          rubric: rubric,
        );
      }

      final response = await chat(
        prompt,
        temperature: 0.3, // Lower temperature for consistent grading
        maxTokens: isEssay ? 2048 : 500,
      );

      final evaluation = json.decode(response) as Map<String, dynamic>;

      // Validate response
      if (!evaluation.containsKey('quality') &&
          !evaluation.containsKey('score')) {
        throw ClaudeException('Invalid evaluation response format');
      }

      // Normalize response format
      final quality = evaluation['quality'] ?? evaluation['score'] ?? 3;

      if (quality is! int || quality < 0 || quality > 5) {
        throw ClaudeException('Invalid quality score: $quality');
      }

      // Calculate points earned if maxPoints provided
      double? pointsEarned;
      if (maxPoints != null) {
        pointsEarned = (quality / 5.0) * maxPoints;
      }

      return {
        'quality': quality,
        'feedback':
            evaluation['feedback'] as String? ?? 'No feedback provided.',
        'strengths': evaluation['strengths'] as List<dynamic>? ?? [],
        'improvements': evaluation['improvements'] as List<dynamic>? ?? [],
        'grammarIssues': evaluation['grammarIssues'] as List<dynamic>? ?? [],
        'structureIssues':
            evaluation['structureIssues'] as List<dynamic>? ?? [],
        'keyPointsCovered':
            evaluation['keyPointsCovered'] as List<dynamic>? ?? [],
        'keyPointsMissing':
            evaluation['keyPointsMissing'] as List<dynamic>? ?? [],
        'pointsEarned': pointsEarned,
        'isFullyCorrect': quality == 5,
        'isPartiallyCorrect': quality >= 3 && quality < 5,
      };
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      // Return fallback evaluation
      return {
        'quality': 3,
        'feedback':
            'Unable to evaluate answer automatically. Please review manually.',
        'strengths': <String>[],
        'improvements': <String>[],
        'grammarIssues': <String>[],
        'structureIssues': <String>[],
        'keyPointsCovered': <String>[],
        'keyPointsMissing': <String>[],
        'pointsEarned': maxPoints != null ? maxPoints * 0.6 : null,
        'isFullyCorrect': false,
        'isPartiallyCorrect': true,
      };
    }
  }

  /// Build comprehensive essay evaluation prompt
  String _buildEssayEvaluationPrompt({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
    String? rubric,
    List<String>? keyPoints,
    int? maxPoints,
    bool checkGrammar = false,
    bool checkStructure = false,
  }) {
    return """
You are an expert educator evaluating a student's essay answer.

QUESTION:
$question

EXPECTED ANSWER/KEY POINTS:
$correctAnswer

${keyPoints != null && keyPoints.isNotEmpty ? '''
KEY POINTS TO COVER:
${keyPoints.map((p) => '- $p').join('\n')}
''' : ''}

${rubric != null ? '''
GRADING RUBRIC:
$rubric
''' : ''}

STUDENT'S ESSAY:
$studentAnswer

---

Evaluate the essay comprehensively and provide:

1. **SCORE (0-5)**: Rate the overall quality
   - 0: No answer or completely incorrect
   - 1: Major misconceptions, minimal understanding
   - 2: Some understanding but significant errors or gaps
   - 3: Adequate understanding, covers basics, minor errors
   - 4: Good understanding, well-written, mostly complete
   - 5: Excellent, thorough, accurate, well-structured

2. **STRENGTHS**: List 2-3 specific things the student did well

3. **IMPROVEMENTS**: List 2-3 specific areas for improvement

${keyPoints != null ? '''
4. **KEY POINTS COVERED**: Which key points were adequately addressed

5. **KEY POINTS MISSING**: Which key points were missed or inadequately covered
''' : ''}

${checkGrammar ? '''
6. **GRAMMAR ISSUES**: List any significant grammar, spelling, or punctuation errors
''' : ''}

${checkStructure ? '''
7. **STRUCTURE ISSUES**: List any issues with essay structure, organization, or flow
''' : ''}

8. **FEEDBACK**: Provide 2-3 sentences of constructive feedback

Return ONLY valid JSON (no markdown, no code blocks):
{
  "quality": 0-5,
  "feedback": "Constructive feedback...",
  "strengths": ["strength 1", "strength 2"],
  "improvements": ["improvement 1", "improvement 2"],
  ${keyPoints != null ? '"keyPointsCovered": ["point 1"], "keyPointsMissing": ["point 2"],' : ''}
  ${checkGrammar ? '"grammarIssues": ["issue 1"], ' : ''}
  ${checkStructure ? '"structureIssues": ["issue 1"]' : ''}
}
""";
  }

  /// Build basic short answer evaluation prompt
  String _buildShortAnswerEvaluationPrompt({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
    String? rubric,
  }) {
    return """
Evaluate this student's answer to the following question:

Question: $question

Correct Answer: $correctAnswer

Student's Answer: $studentAnswer

${rubric != null ? 'Grading Rubric: $rubric\n' : ''}

Evaluate the student's answer and provide:
1. Quality Score (0-5):
   - 0: Completely incorrect or no answer
   - 1: Major misconceptions, minimal understanding
   - 2: Some understanding but significant errors
   - 3: Adequate understanding, minor errors
   - 4: Good understanding, mostly correct
   - 5: Excellent, complete and accurate

2. Feedback: Brief constructive feedback (2-3 sentences)

Return ONLY valid JSON (no markdown):
{
  "quality": 0-5,
  "feedback": "Your constructive feedback here..."
}
""";
  }

  /// Legacy method - maintained for backward compatibility
  @Deprecated('Use evaluateAnswer with enhanced parameters instead')
  Future<Map<String, dynamic>> evaluateAnswerBasic({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
    String? rubric,
  }) async {
    try {
      final prompt = """
Evaluate this student's answer to the following question:

Question: $question

Correct Answer: $correctAnswer

Student's Answer: $studentAnswer

${rubric != null ? 'Grading Rubric: $rubric\n' : ''}

Evaluate the student's answer and provide:
1. Quality Score (0-5):
   - 0: Completely incorrect or no answer
   - 1: Major misconceptions, minimal understanding
   - 2: Some understanding but significant errors
   - 3: Adequate understanding, minor errors
   - 4: Good understanding, mostly correct
   - 5: Excellent, complete and accurate

2. Feedback: Brief constructive feedback (2-3 sentences)

Return ONLY valid JSON (no markdown):
{
  "quality": 0-5,
  "feedback": "Your constructive feedback here..."
}
""";

      final response = await chat(
        prompt,
        temperature: 0.3, // Lower temperature for consistent grading
        maxTokens: 500,
      );

      final evaluation = json.decode(response) as Map<String, dynamic>;

      // Validate response
      if (!evaluation.containsKey('quality') ||
          !evaluation.containsKey('feedback')) {
        throw ClaudeException('Invalid evaluation response format');
      }

      final quality = evaluation['quality'];
      if (quality is! int || quality < 0 || quality > 5) {
        throw ClaudeException('Invalid quality score: $quality');
      }

      return {
        'quality': quality,
        'feedback': evaluation['feedback'] as String,
      };
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      // Return fallback evaluation
      return {
        'quality': 3,
        'feedback':
            'Unable to evaluate answer automatically. Please review manually.',
      };
    }
  }

  /// Generate flashcards from a topic
  ///
  /// Creates educational flashcards for a specific topic with key points
  Future<List<Map<String, dynamic>>> generateFlashcardsFromTopic({
    required String topic,
    required List<String> keyPoints,
    String? context,
    int count = 5,
    String difficulty = 'medium',
  }) async {
    try {
      final keyPointsFormatted = keyPoints
          .asMap()
          .entries
          .map((e) => '${e.key + 1}. ${e.value}')
          .join('\n');

      final prompt = """
Create $count educational flashcards using the LEARN-THEN-TEST format for the topic: "$topic"

${context != null ? 'Context: $context\n' : ''}

Key Points to Cover:
$keyPointsFormatted

Difficulty Level: $difficulty

CRITICAL FORMAT REQUIREMENTS:
- FRONT = Concept notes for READING and LEARNING (3-4 sentences minimum)
- BACK = Practical example + Test question with 4 multiple choice options

Create flashcards that:
1. Have substantial conceptNotes for learning (not just definitions)
2. Include real-world examples demonstrating the concept
3. Test APPLICATION and understanding, not just memorization
4. Have 4 plausible multiple choice options
5. Provide detailed explanations

Return ONLY valid JSON array (no markdown, no code blocks):
[
  {
    "concept": "Concept name or title",
    "conceptNotes": "Detailed explanation for reading and understanding. Should be 3-4 complete sentences that teach the concept thoroughly. Include key terminology, relationships, and why this concept matters.",
    "example": "Practical real-world example demonstrating the concept in action. Should be 2-3 sentences showing how this concept applies in a concrete scenario.",
    "question": "Application question that tests understanding and critical thinking. Should require applying the concept to a new situation, not just recalling facts.",
    "options": [
      "Option A - plausible but incorrect distractor",
      "Option B - correct answer that demonstrates understanding",
      "Option C - plausible but incorrect distractor",
      "Option D - plausible but incorrect distractor"
    ],
    "correctAnswer": 1,
    "explanation": "Detailed explanation of why option B is correct and why the other options are incorrect. Should reinforce the concept and help learning.",
    "difficulty": "$difficulty"
  }
]

IMPORTANT RULES:
1. conceptNotes MUST be substantial (minimum 3-4 sentences)
2. example MUST show the concept in a real-world context
3. question MUST test application, not just recall
4. All 4 options MUST be plausible to make students think
5. correctAnswer is the zero-based index (0, 1, 2, or 3)
6. explanation MUST explain why the correct answer is right AND why others are wrong

Create exactly $count flashcards.
""";

      final response = await chat(
        prompt,
        temperature: 0.7, // Balanced creativity for educational content
        maxTokens: 8192, // Increased for longer content
      );

      final flashcards = json.decode(response) as List<dynamic>;

      return flashcards.cast<Map<String, dynamic>>();
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      // Return empty list on error
      return [];
    }
  }

  /// Generate flashcards from raw content/notes
  ///
  /// Analyzes content and creates flashcards automatically
  Future<List<Map<String, dynamic>>> generateFlashcardsFromContent({
    required String content,
    required String title,
    int count = 10,
    String difficulty = 'medium',
  }) async {
    try {
      final prompt = '''
Analyze the following educational content and create $count flashcards using the LEARN-THEN-TEST format:

Title: $title

Content:
$content

Instructions:
1. Identify the most important concepts, facts, and relationships
2. Create concept-based flashcards with learning content on front
3. Include practical examples and application questions
4. Ensure variety (definitions, applications, comparisons, cause-effect)
5. Difficulty level: $difficulty

Return ONLY valid JSON array (no markdown, no code blocks):
[
  {
    "concept": "Concept name or title",
    "conceptNotes": "Detailed explanation for reading and understanding. Minimum 3-4 complete sentences that teach the concept thoroughly.",
    "example": "Practical real-world example demonstrating the concept. 2-3 sentences showing concrete application.",
    "question": "Application question testing understanding and critical thinking, not just memorization.",
    "options": [
      "Option A - plausible but incorrect",
      "Option B - correct answer",
      "Option C - plausible but incorrect",
      "Option D - plausible but incorrect"
    ],
    "correctAnswer": 1,
    "explanation": "Detailed explanation of why the correct answer is right and why others are wrong.",
    "difficulty": "$difficulty"
  }
]

CRITICAL RULES:
- conceptNotes must be substantial (3-4+ sentences)
- example must show real-world application
- question must test APPLICATION, not memorization
- All options must be plausible
- correctAnswer is zero-based index (0-3)
- explanation must teach, not just confirm

Create exactly $count flashcards covering different aspects of the content.
''';

      final response = await chat(
        prompt,
        temperature: 0.7,
        maxTokens: 8192, // Increased for longer content
      );

      final flashcards = json.decode(response) as List<dynamic>;

      return flashcards.cast<Map<String, dynamic>>();
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      return [];
    }
  }

  /// Generate flashcards from structured notes
  ///
  /// Creates flashcards from user's formatted study notes
  Future<List<Map<String, dynamic>>> generateFlashcardsFromNotes({
    required String notes,
    required String subject,
    int count = 10,
  }) async {
    try {
      final prompt = '''
Transform these study notes into $count effective flashcards:

Subject: $subject

Notes:
$notes

Guidelines:
1. Extract key facts, concepts, and relationships
2. Create clear question-answer pairs
3. Add helpful explanations for each
4. Cover breadth of the notes
5. Make them suitable for spaced repetition

Return ONLY valid JSON array (no markdown):
[
  {
    "front": "Question based on the notes",
    "back": "Concise answer",
    "explanation": "Additional context and why it matters",
    "difficulty": "easy|medium|hard"
  }
]

Ensure flashcards are well-distributed across all content in the notes.
''';

      final response = await chat(
        prompt,
        temperature: 0.7,
        maxTokens: 4096,
      );

      final flashcards = json.decode(response) as List<dynamic>;

      return flashcards.cast<Map<String, dynamic>>();
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      return [];
    }
  }

  /// Generate variation flashcard for failed concept
  ///
  /// Creates a NEW flashcard testing the same concept from a different angle
  /// to prevent memorization and ensure true understanding
  ///
  /// Returns a single flashcard with NEW example and question
  Future<Map<String, dynamic>> generateVariationFlashcard({
    required String originalConcept,
    required String originalQuestion,
    required String userId,
  }) async {
    try {
      final prompt = '''
You are an expert educational content creator. A student failed to answer this flashcard correctly:

**Original Concept:** $originalConcept

**Original Question:** $originalQuestion

Generate a VARIATION flashcard that:
1. Tests the SAME underlying concept
2. Uses a DIFFERENT example/scenario
3. Asks the question in a DIFFERENT way
4. Maintains similar difficulty level
5. Has 4 multiple choice options with one correct answer

The goal is to test true understanding, not memorization of the previous answer.

Return ONLY valid JSON (no markdown):
{
  "concept": "Same concept as original",
  "conceptNotes": "Brief explanation of the concept (2-3 sentences)",
  "example": "NEW real-world example illustrating the concept",
  "question": "NEW question testing the same concept differently",
  "options": ["Option A", "Option B", "Option C", "Option D"],
  "correctAnswer": 0,
  "explanation": "Why the correct answer is right and what the concept teaches"
}

Make the variation creative but educationally sound.
''';

      final response = await chat(
        prompt,
        systemPrompt:
            'You are an expert at creating educational content that tests true understanding.',
        temperature: 0.8, // Higher temperature for creative variations
        maxTokens: 2048,
      );

      // Parse JSON response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);
      if (jsonMatch == null) {
        throw Exception('Failed to parse variation flashcard JSON');
      }

      final jsonStr = jsonMatch.group(0)!;
      final variationData = json.decode(jsonStr) as Map<String, dynamic>;

      return variationData;
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      // Return fallback variation if AI fails
      return {
        'concept': originalConcept,
        'conceptNotes': 'Review the concept again to strengthen understanding.',
        'example': 'Consider how this concept applies in different contexts.',
        'question': 'How would you explain $originalConcept in your own words?',
        'options': [
          'I understand it fully and can teach it',
          'I understand the basics',
          'I need to review more',
          'I\'m still confused'
        ],
        'correctAnswer': 0,
        'explanation':
            'True mastery means being able to explain and apply the concept in various situations.',
      };
    }
  }

  /// Dispose of resources
  void dispose() {
    _client.close();
  }
}

/// Custom exception for Claude API errors
class ClaudeException implements Exception {
  final String message;
  final int? statusCode;

  ClaudeException(this.message, {this.statusCode});

  @override
  String toString() =>
      'ClaudeException: $message${statusCode != null ? ' (HTTP $statusCode)' : ''}';
}
