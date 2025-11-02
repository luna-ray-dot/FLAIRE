import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/chatgpt_service.dart';
import '../utils/logger.dart';

/// Socratic Tutoring Service
///
/// Implements Socratic method teaching with:
/// - Progressive questioning
/// - Intelligent hint generation
/// - Dialogue-based learning
/// - Critical thinking development
class SocraticTutoringService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ChatGPTService _chatGPTService;

  SocraticTutoringService({required ChatGPTService chatGPTService})
      : _chatGPTService = chatGPTService;

  /// Generate Socratic questions for a topic
  Future<List<String>> generateSocraticQuestions({
    required String topic,
    required String difficulty,
    int count = 5,
  }) async {
    try {
      final prompt = '''
Generate $count Socratic questions for learning about: $topic

Difficulty level: $difficulty

Follow the Socratic method principles:
1. Start with fundamental concepts
2. Build on previous understanding
3. Encourage critical thinking
4. Guide discovery through questions
5. Avoid direct answers

Format: Return only the questions, one per line, numbered 1-$count.
''';

      final response = await _chatGPTService.getChatCompletion(
        messages: [
          {
            'role': 'system',
            'content':
                'You are a Socratic tutor who teaches through guided questioning.'
          },
          {'role': 'user', 'content': prompt},
        ],
      );

      // Parse response into questions
      final questions = response
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .map((line) => line.replaceAll(RegExp(r'^\d+\.\s*'), '').trim())
          .where((q) => q.isNotEmpty && q.contains('?'))
          .toList();

      return questions;
    } catch (e) {
      Logger.error('Error generating Socratic questions: $e');
      return _getFallbackQuestions(topic);
    }
  }

  /// Generate progressive hints for a question
  Future<List<String>> generateProgressiveHints({
    required String question,
    required String topic,
    int hintCount = 3,
  }) async {
    try {
      final prompt = '''
Question: $question
Topic: $topic

Generate $hintCount progressive hints that:
1. Start very subtle (make student think)
2. Gradually become more specific
3. Never give the direct answer
4. Guide thinking process
5. Build on each previous hint

Format: Return only the hints, one per line, numbered 1-$hintCount.
''';

      final response = await _chatGPTService.getChatCompletion(
        messages: [
          {
            'role': 'system',
            'content': 'You are a Socratic tutor providing progressive hints.'
          },
          {'role': 'user', 'content': prompt},
        ],
      );

      final hints = response
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .map((line) => line.replaceAll(RegExp(r'^\d+\.\s*'), '').trim())
          .where((h) => h.isNotEmpty)
          .toList();

      return hints.take(hintCount).toList();
    } catch (e) {
      Logger.error('Error generating hints: $e');
      return [
        'Think about the fundamental concepts involved.',
        'Consider how this relates to what you already know.',
        'What would happen if you applied this principle?',
      ];
    }
  }

  /// Evaluate student's answer using Socratic approach
  Future<Map<String, dynamic>> evaluateAnswer({
    required String question,
    required String studentAnswer,
    required String topic,
  }) async {
    try {
      final prompt = '''
Question: $question
Student's Answer: $studentAnswer
Topic: $topic

Using the Socratic method, evaluate this answer:
1. Identify what the student understands correctly
2. Find gaps in reasoning
3. Suggest guiding questions to improve thinking
4. Don't give the answer directly

Format your response as:
UNDERSTANDING: [What they got right]
GAPS: [What's missing or incorrect]
NEXT_QUESTIONS: [2-3 follow-up questions to guide them]
ENCOURAGEMENT: [Positive feedback]
''';

      final response = await _chatGPTService.getChatCompletion(
        messages: [
          {
            'role': 'system',
            'content': 'You are a Socratic tutor evaluating student reasoning.'
          },
          {'role': 'user', 'content': prompt},
        ],
      );

      // Parse response
      final lines = response.split('\n');
      String understanding = '';
      String gaps = '';
      List<String> nextQuestions = [];
      String encouragement = '';

      String currentSection = '';
      for (final line in lines) {
        if (line.startsWith('UNDERSTANDING:')) {
          currentSection = 'understanding';
          understanding = line.replaceFirst('UNDERSTANDING:', '').trim();
        } else if (line.startsWith('GAPS:')) {
          currentSection = 'gaps';
          gaps = line.replaceFirst('GAPS:', '').trim();
        } else if (line.startsWith('NEXT_QUESTIONS:')) {
          currentSection = 'questions';
        } else if (line.startsWith('ENCOURAGEMENT:')) {
          currentSection = 'encouragement';
          encouragement = line.replaceFirst('ENCOURAGEMENT:', '').trim();
        } else if (line.trim().isNotEmpty) {
          if (currentSection == 'understanding') {
            understanding += ' ${line.trim()}';
          } else if (currentSection == 'gaps') {
            gaps += ' ${line.trim()}';
          } else if (currentSection == 'questions' && line.contains('?')) {
            nextQuestions.add(line.replaceAll(RegExp(r'^\d+\.\s*'), '').trim());
          } else if (currentSection == 'encouragement') {
            encouragement += ' ${line.trim()}';
          }
        }
      }

      return {
        'understanding': understanding,
        'gaps': gaps,
        'nextQuestions': nextQuestions,
        'encouragement': encouragement,
        'needsGuidance': gaps.isNotEmpty,
      };
    } catch (e) {
      Logger.error('Error evaluating answer: $e');
      return {
        'understanding': 'I can see you\'re thinking about this carefully.',
        'gaps': 'Let\'s explore this further together.',
        'nextQuestions': ['What made you think of that approach?'],
        'encouragement': 'Keep thinking critically!',
        'needsGuidance': true,
      };
    }
  }

  /// Start Socratic dialogue session
  Future<String> startDialogue({
    required String topic,
    required String initialQuestion,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Create dialogue session in Firestore
      final dialogueRef =
          await _firestore.collection('socratic_dialogues').add({
        'userId': userId,
        'topic': topic,
        'initialQuestion': initialQuestion,
        'messages': [],
        'startedAt': FieldValue.serverTimestamp(),
        'status': 'active',
      });

      // Generate opening question
      final openingQuestion =
          await _generateOpeningQuestion(topic, initialQuestion);

      // Add to dialogue
      await dialogueRef.update({
        'messages': FieldValue.arrayUnion([
          {
            'role': 'tutor',
            'content': openingQuestion,
            'timestamp': DateTime.now().toIso8601String(),
          }
        ])
      });

      return dialogueRef.id;
    } catch (e) {
      Logger.error('Error starting dialogue: $e');
      rethrow;
    }
  }

  /// Continue Socratic dialogue
  Future<String> continueDialogue({
    required String dialogueId,
    required String studentResponse,
  }) async {
    try {
      final dialogueDoc = await _firestore
          .collection('socratic_dialogues')
          .doc(dialogueId)
          .get();

      if (!dialogueDoc.exists) throw Exception('Dialogue not found');

      final data = dialogueDoc.data()!;
      final topic = data['topic'] as String;
      final messages =
          List<Map<String, dynamic>>.from(data['messages'] as List);

      // Build conversation context
      final conversationContext =
          messages.map((m) => '${m['role']}: ${m['content']}').join('\n');

      final prompt = '''
Topic: $topic
Conversation so far:
$conversationContext

Student's latest response: $studentResponse

As a Socratic tutor:
1. Acknowledge their thinking
2. Ask a follow-up question that deepens understanding
3. Guide them toward discovering the answer themselves
4. Build on what they just said

Return only your next question.
''';

      final tutorResponse = await _chatGPTService.getChatCompletion(
        messages: [
          {
            'role': 'system',
            'content': 'You are a Socratic tutor engaging in dialogue.'
          },
          {'role': 'user', 'content': prompt},
        ],
      );

      // Update dialogue
      await _firestore.collection('socratic_dialogues').doc(dialogueId).update({
        'messages': FieldValue.arrayUnion([
          {
            'role': 'student',
            'content': studentResponse,
            'timestamp': DateTime.now().toIso8601String(),
          },
          {
            'role': 'tutor',
            'content': tutorResponse,
            'timestamp': DateTime.now().toIso8601String(),
          },
        ])
      });

      return tutorResponse;
    } catch (e) {
      Logger.error('Error continuing dialogue: $e');
      return 'That\'s an interesting point. Can you tell me more about why you think that?';
    }
  }

  /// Generate opening question
  Future<String> _generateOpeningQuestion(String topic, String context) async {
    final prompt = '''
Topic: $topic
Context: $context

Generate an engaging opening question that:
1. Assesses current understanding
2. Activates prior knowledge
3. Is open-ended
4. Encourages thinking

Return only the question.
''';

    try {
      return await _chatGPTService.getChatCompletion(
        messages: [
          {
            'role': 'system',
            'content': 'You are a Socratic tutor starting a learning dialogue.'
          },
          {'role': 'user', 'content': prompt},
        ],
      );
    } catch (e) {
      return 'What do you already know about $topic?';
    }
  }

  /// Fallback questions if AI fails
  List<String> _getFallbackQuestions(String topic) {
    return [
      'What do you already know about $topic?',
      'Can you explain this concept in your own words?',
      'What questions do you have about $topic?',
      'How does this relate to what you\'ve learned before?',
      'What would happen if we changed one aspect of this?',
    ];
  }
}
