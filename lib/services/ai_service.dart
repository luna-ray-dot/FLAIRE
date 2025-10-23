import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/environment_config.dart';

class AIService {
  factory AIService() => _instance;
  AIService._internal();
  static final AIService _instance = AIService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // AI Service Configuration
  static const String _openaiBaseUrl = 'https://api.openai.com/v1';
  // ignore: unused_field
  static const String _geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta';

  // Get API key from environment configuration
  String? get _apiKey {
    try {
      // Import environment config
      return EnvironmentConfig.openAIApiKey;
    } catch (e) {
      // Fallback to local generation if API key not available
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> generateQuestions({
    required String text,
    required int count,
    required String difficulty,
    required String subject,
  }) async {
    try {
      // Log the request for analytics
      await _logQuestionGenerationRequest(text, count, difficulty, subject);

      // Try OpenAI first, fallback to local generation
      if (_apiKey != null && _apiKey!.isNotEmpty) {
        try {
          return await _generateQuestionsWithOpenAI(
              text, count, difficulty, subject);
        } catch (e) {
          // Fallback to local generation
          return _generateQuestionsLocally(text, count, difficulty, subject);
        }
      } else {
        return _generateQuestionsLocally(text, count, difficulty, subject);
      }
    } catch (e) {
      // Final fallback to basic generation
      return _generateQuestionsLocally(text, count, difficulty, subject);
    }
  }

  Future<List<Map<String, dynamic>>> _generateQuestionsWithOpenAI(
      String text, int count, String difficulty, String subject) async {
    final prompt =
        _buildQuestionGenerationPrompt(text, count, difficulty, subject);

    final response = await http.post(
      Uri.parse('$_openaiBaseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-3.5-turbo',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert educational content creator. Generate high-quality multiple choice questions based on the provided text.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'max_tokens': 2000,
        'temperature': 0.7,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'];
      return _parseOpenAIResponse(content);
    } else {
      throw Exception('OpenAI API error: ${response.statusCode}');
    }
  }

  String _buildQuestionGenerationPrompt(
      String text, int count, String difficulty, String subject) {
    return '''
Generate $count multiple choice questions about the following $subject text. 
Difficulty level: $difficulty

Text content:
$text

For each question, provide:
1. A clear, well-formulated question
2. Four answer options (A, B, C, D)
3. The correct answer
4. A brief explanation
5. A helpful hint

Format the response as JSON with this structure:
[
  {
    "question": "Question text here?",
    "options": ["Option A", "Option B", "Option C", "Option D"],
    "correctAnswer": "Option A",
    "explanation": "Explanation here",
    "hint": "Hint here",
    "difficulty": "$difficulty"
  }
]

Make sure questions are:
- Relevant to the text content
- Appropriate for $difficulty level
- Clear and unambiguous
- Educational and thought-provoking
''';
  }

  List<Map<String, dynamic>> _parseOpenAIResponse(String content) {
    try {
      // Clean the response and extract JSON
      final jsonStart = content.indexOf('[');
      final jsonEnd = content.lastIndexOf(']') + 1;

      if (jsonStart != -1 && jsonEnd != -1) {
        final jsonString = content.substring(jsonStart, jsonEnd);
        final List<dynamic> questions = jsonDecode(jsonString);

        return questions
            .map((q) => {
                  'id':
                      'ai_${DateTime.now().millisecondsSinceEpoch}_${questions.indexOf(q)}',
                  'question': q['question'] ?? '',
                  'options': List<String>.from(q['options'] ?? []),
                  'correctAnswer': q['correctAnswer'] ?? '',
                  'explanation': q['explanation'] ?? '',
                  'hint': q['hint'] ?? '',
                  'difficulty': q['difficulty'] ?? 'medium',
                })
            .toList();
      }
    } catch (e) {
      // If parsing fails, fallback to local generation
    }

    return [];
  }

  List<Map<String, dynamic>> _generateQuestionsLocally(
      String text, int count, String difficulty, String subject) {
    // Analyze text to extract key concepts
    final concepts = _extractConcepts(text, subject);

    // Generate questions based on concepts and difficulty
    return _generateQuestionsFromConcepts(concepts, count, difficulty, subject);
  }

  Future<void> _logQuestionGenerationRequest(
      String text, int count, String difficulty, String subject) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('ai_usage_logs').add({
          'userId': user.uid,
          'type': 'question_generation',
          'textLength': text.length,
          'questionCount': count,
          'difficulty': difficulty,
          'subject': subject,
          'timestamp': DateTime.now(),
        });
      }
    } catch (e) {
      // Log error silently
    }
  }

  List<String> _extractConcepts(String text, String subject) {
    // Simple concept extraction - in production, this would use NLP
    final words = text.toLowerCase().split(RegExp(r'\s+'));
    final conceptMap = <String, int>{};

    // Count important words (longer than 4 characters, not common words)
    final commonWords = {
      'the',
      'and',
      'for',
      'are',
      'but',
      'not',
      'you',
      'all',
      'can',
      'had',
      'her',
      'was',
      'one',
      'our',
      'out',
      'day',
      'get',
      'has',
      'him',
      'his',
      'how',
      'its',
      'may',
      'new',
      'now',
      'old',
      'see',
      'two',
      'way',
      'who',
      'boy',
      'did',
      'man',
      'oil',
      'sit',
      'try',
      'use',
      'very',
      'want',
      'with',
      'been',
      'good',
      'have',
      'into',
      'like',
      'must',
      'only',
      'over',
      'such',
      'take',
      'than',
      'them',
      'well',
      'were'
    };

    for (final word in words) {
      final cleanWord = word.replaceAll(RegExp(r'[^\w]'), '');
      if (cleanWord.length > 4 && !commonWords.contains(cleanWord)) {
        conceptMap[cleanWord] = (conceptMap[cleanWord] ?? 0) + 1;
      }
    }

    // Return top concepts
    final sortedConcepts = conceptMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedConcepts.take(20).map((e) => e.key).toList();
  }

  List<Map<String, dynamic>> _generateQuestionsFromConcepts(
      List<String> concepts, int count, String difficulty, String subject) {
    final questions = <Map<String, dynamic>>[];
    // ignore: unused_local_variable
    final random = Random();

    for (int i = 0; i < count; i++) {
      if (concepts.isEmpty) break;

      final concept = concepts[random.nextInt(concepts.length)];
      final questionType = _getQuestionType(difficulty);

      questions.add(_generateQuestionForConcept(
          concept, questionType, difficulty, subject, i));
    }

    return questions;
  }

  String _getQuestionType(String difficulty) {
    final random = Random();
    switch (difficulty) {
      case 'easy':
        return ['definition', 'fact'][random.nextInt(2)];
      case 'medium':
        return ['definition', 'fact', 'application'][random.nextInt(3)];
      case 'hard':
        return ['application', 'analysis', 'synthesis'][random.nextInt(3)];
      default:
        return [
          'definition',
          'fact',
          'application',
          'analysis'
        ][random.nextInt(4)];
    }
  }

  Map<String, dynamic> _generateQuestionForConcept(String concept,
      String questionType, String difficulty, String subject, int index) {
    switch (questionType) {
      case 'definition':
        return {
          'id': 'q_${DateTime.now().millisecondsSinceEpoch}_$index',
          'question': 'What is $concept in $subject?',
          'options': _generateDefinitionOptions(concept, subject),
          'correctAnswer': _generateDefinitionAnswer(concept, subject),
          'explanation':
              'The correct answer defines $concept as it relates to $subject.',
          'difficulty': difficulty,
          'hint': 'Think about the basic definition of $concept',
        };

      case 'fact':
        return {
          'id': 'q_${DateTime.now().millisecondsSinceEpoch}_$index',
          'question': 'Which of the following is true about $concept?',
          'options': _generateFactOptions(concept, subject),
          'correctAnswer': _generateFactAnswer(concept, subject),
          'explanation':
              'This statement accurately describes $concept in the context of $subject.',
          'difficulty': difficulty,
          'hint': 'Consider the key characteristics of $concept',
        };

      case 'application':
        return {
          'id': 'q_${DateTime.now().millisecondsSinceEpoch}_$index',
          'question': 'How would you apply $concept in a $subject scenario?',
          'options': _generateApplicationOptions(concept, subject),
          'correctAnswer': _generateApplicationAnswer(concept, subject),
          'explanation':
              'This approach correctly applies $concept principles to solve the problem.',
          'difficulty': difficulty,
          'hint': 'Think about practical applications of $concept',
        };

      case 'analysis':
        return {
          'id': 'q_${DateTime.now().millisecondsSinceEpoch}_$index',
          'question':
              'What is the relationship between $concept and other $subject elements?',
          'options': _generateAnalysisOptions(concept, subject),
          'correctAnswer': _generateAnalysisAnswer(concept, subject),
          'explanation':
              'This analysis correctly identifies the relationship between $concept and other $subject components.',
          'difficulty': difficulty,
          'hint': 'Consider how $concept interacts with other concepts',
        };

      default:
        return {
          'id': 'q_${DateTime.now().millisecondsSinceEpoch}_$index',
          'question': 'What is $concept?',
          'options': ['Option A', 'Option B', 'Option C', 'Option D'],
          'correctAnswer': 'Option A',
          'explanation': 'This is the correct answer about $concept.',
          'difficulty': difficulty,
          'hint': 'Think about $concept',
        };
    }
  }

  List<String> _generateDefinitionOptions(String concept, String subject) {
    return [
      'A fundamental principle in $subject',
      'A type of $subject methodology',
      'A $subject technique',
      'A $subject concept',
    ];
  }

  String _generateDefinitionAnswer(String concept, String subject) {
    return 'A fundamental principle in $subject';
  }

  List<String> _generateFactOptions(String concept, String subject) {
    return [
      '$concept is essential for $subject',
      '$concept is rarely used in $subject',
      '$concept is unrelated to $subject',
      '$concept is outdated in $subject',
    ];
  }

  String _generateFactAnswer(String concept, String subject) {
    return '$concept is essential for $subject';
  }

  List<String> _generateApplicationOptions(String concept, String subject) {
    return [
      'Use $concept to solve problems',
      'Ignore $concept principles',
      'Apply $concept randomly',
      'Avoid using $concept',
    ];
  }

  String _generateApplicationAnswer(String concept, String subject) {
    return 'Use $concept to solve problems';
  }

  List<String> _generateAnalysisOptions(String concept, String subject) {
    return [
      '$concept interacts with other $subject elements',
      '$concept is isolated in $subject',
      '$concept conflicts with $subject',
      '$concept is independent of $subject',
    ];
  }

  String _generateAnalysisAnswer(String concept, String subject) {
    return '$concept interacts with other $subject elements';
  }

  Future<String> generateExplanation({
    required String question,
    required String correctAnswer,
    required String subject,
  }) async {
    try {
      // Try OpenAI API first
      final openAIExplanation = await _generateExplanationWithOpenAI(
        question: question,
        correctAnswer: correctAnswer,
        subject: subject,
      );

      if (openAIExplanation.isNotEmpty) {
        return openAIExplanation;
      }

      // Fallback to local generation
      return _generateExplanationLocally(
        question: question,
        correctAnswer: correctAnswer,
        subject: subject,
      );
    } catch (e) {
      return 'Explanation not available due to an error: $e';
    }
  }

  Future<List<String>> generateHints({
    required String question,
    required String subject,
  }) async {
    try {
      // Try OpenAI API first
      final openAIHints = await _generateHintsWithOpenAI(
        question: question,
        subject: subject,
      );

      if (openAIHints.isNotEmpty) {
        return openAIHints;
      }

      // Fallback to local generation
      return _generateHintsLocally(
        question: question,
        subject: subject,
      );
    } catch (e) {
      return ['Hint not available due to an error: $e'];
    }
  }

  // OpenAI API methods for explanations and hints
  Future<String> _generateExplanationWithOpenAI({
    required String question,
    required String correctAnswer,
    required String subject,
  }) async {
    try {
      final prompt = '''
You are an expert educational tutor. Generate a clear, concise explanation for why the given answer is correct.

Question: $question
Correct Answer: $correctAnswer
Subject: $subject

Provide a detailed explanation that:
1. Explains why this answer is correct
2. References key concepts from $subject
3. Is educational and helps the student understand
4. Is 2-3 sentences long

Explanation:''';

      final response = await http.post(
        Uri.parse('$_openaiBaseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are an expert educational tutor who provides clear, helpful explanations.'
            },
            {'role': 'user', 'content': prompt}
          ],
          'max_tokens': 200,
          'temperature': 0.7,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'].trim();
      }

      return '';
    } catch (e) {
      return '';
    }
  }

  Future<List<String>> _generateHintsWithOpenAI({
    required String question,
    required String subject,
  }) async {
    try {
      final prompt = '''
You are an expert educational tutor. Generate 3 helpful hints for this question without giving away the answer.

Question: $question
Subject: $subject

Provide 3 hints that:
1. Guide the student toward the correct thinking
2. Reference relevant concepts from $subject
3. Are progressively more helpful
4. Don't reveal the answer directly

Format as a numbered list:''';

      final response = await http.post(
        Uri.parse('$_openaiBaseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are an expert educational tutor who provides helpful hints without giving away answers.'
            },
            {'role': 'user', 'content': prompt}
          ],
          'max_tokens': 300,
          'temperature': 0.7,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'].trim();
        return _parseHintsFromResponse(content);
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  // Local fallback methods
  String _generateExplanationLocally({
    required String question,
    required String correctAnswer,
    required String subject,
  }) {
    final explanations = [
      'This answer is correct because it demonstrates a fundamental understanding of $subject principles.',
      'The correct answer aligns with the core concepts and theories in $subject.',
      'This response shows proper application of $subject knowledge and reasoning.',
      'The answer is accurate based on established $subject methodologies and evidence.',
      'This choice reflects the correct understanding of $subject concepts and their practical application.',
    ];

    return explanations[DateTime.now().millisecond % explanations.length];
  }

  List<String> _generateHintsLocally({
    required String question,
    required String subject,
  }) {
    return [
      'Consider the key concepts and principles in $subject',
      'Think about the most logical and evidence-based answer',
      'Eliminate options that contradict fundamental $subject knowledge',
    ];
  }

  List<String> _parseHintsFromResponse(String response) {
    final hints = <String>[];
    final lines = response.split('\n');

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty &&
          (trimmed.startsWith(RegExp(r'^\d+\.')) ||
              trimmed.startsWith('-') ||
              trimmed.startsWith('•'))) {
        // Remove numbering/bullets
        final hint = trimmed.replaceFirst(RegExp(r'^[\d\.\-\•\s]+'), '').trim();
        if (hint.isNotEmpty) {
          hints.add(hint);
        }
      }
    }

    return hints.take(3).toList();
  }
}
