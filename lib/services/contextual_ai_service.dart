import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/cache/enhanced_cache_service.dart';
import 'chatgpt_service_v2.dart';

/// Message in a conversation
class ChatMessage {
  final String role; // 'system', 'user', 'assistant'
  final String content;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.content,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'role': role,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      role: map['role'] as String,
      content: map['content'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}

/// User learning profile for personalized AI responses
class LearningProfile {
  final String userId;
  final String learningStyle; // 'visual', 'auditory', 'kinesthetic', 'reading'
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> preferredSubjects;
  final int studyHoursPerDay;
  final String difficultyPreference; // 'easy', 'medium', 'hard'

  LearningProfile({
    required this.userId,
    this.learningStyle = 'visual',
    this.strengths = const [],
    this.weaknesses = const [],
    this.preferredSubjects = const [],
    this.studyHoursPerDay = 2,
    this.difficultyPreference = 'medium',
  });

  factory LearningProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      return LearningProfile(userId: doc.id);
    }

    return LearningProfile(
      userId: doc.id,
      learningStyle: data['learningStyle'] as String? ?? 'visual',
      strengths: List<String>.from(data['strengths'] ?? []),
      weaknesses: List<String>.from(data['weaknesses'] ?? []),
      preferredSubjects: List<String>.from(data['preferredSubjects'] ?? []),
      studyHoursPerDay: data['studyHoursPerDay'] as int? ?? 2,
      difficultyPreference: data['difficultyPreference'] as String? ?? 'medium',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'learningStyle': learningStyle,
      'strengths': strengths,
      'weaknesses': weaknesses,
      'preferredSubjects': preferredSubjects,
      'studyHoursPerDay': studyHoursPerDay,
      'difficultyPreference': difficultyPreference,
    };
  }
}

/// Contextual AI service with conversation memory and personalization
class ContextualAIService {
  final ChatGPTServiceV2 _chatGPTService;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final EnhancedCacheService _cache = EnhancedCacheService.instance;

  // Conversation history per user (in-memory)
  final Map<String, List<ChatMessage>> _conversationHistory = {};

  // Maximum messages to keep in history (last 10 exchanges = 20 messages)
  static const int _maxHistoryMessages = 20;

  // Cache TTL for learning profiles
  static const Duration _profileCacheTTL = Duration(hours: 24);

  ContextualAIService(this._chatGPTService);

  /// Get user's learning profile
  Future<LearningProfile> _getUserLearningProfile(String userId) async {
    // Check cache first
    final cacheKey = 'learning_profile_$userId';
    final cached = await _cache.get<LearningProfile>(cacheKey);

    if (cached != null) {
      return cached;
    }

    // Fetch from Firestore
    try {
      final doc =
          await _firestore.collection('learningProfiles').doc(userId).get();

      final profile = doc.exists
          ? LearningProfile.fromFirestore(doc)
          : LearningProfile(userId: userId);

      // Cache the profile
      await _cache.set(cacheKey, profile, duration: _profileCacheTTL);

      return profile;
    } catch (e) {
      print('Error loading learning profile: $e');
      return LearningProfile(userId: userId);
    }
  }

  /// Save user's learning profile
  Future<void> saveLearningProfile(LearningProfile profile) async {
    try {
      await _firestore
          .collection('learningProfiles')
          .doc(profile.userId)
          .set(profile.toMap());

      // Update cache
      final cacheKey = 'learning_profile_${profile.userId}';
      await _cache.set(cacheKey, profile, duration: _profileCacheTTL);
    } catch (e) {
      print('Error saving learning profile: $e');
      throw Exception('Failed to save learning profile: $e');
    }
  }

  /// Generate personalized system prompt based on user's learning profile
  String _generateSystemPrompt(LearningProfile profile) {
    final buffer = StringBuffer();

    buffer.writeln(
        'You are a personalized AI tutor for a ${profile.learningStyle} learner.');
    buffer.writeln();

    if (profile.strengths.isNotEmpty) {
      buffer.writeln('Their strengths: ${profile.strengths.join(', ')}');
    }

    if (profile.weaknesses.isNotEmpty) {
      buffer.writeln('Their struggles: ${profile.weaknesses.join(', ')}');
    }

    if (profile.preferredSubjects.isNotEmpty) {
      buffer.writeln('They enjoy: ${profile.preferredSubjects.join(', ')}');
    }

    buffer.writeln();
    buffer.writeln(
        'Study time available: ${profile.studyHoursPerDay} hours per day');
    buffer.writeln('Difficulty preference: ${profile.difficultyPreference}');
    buffer.writeln();

    buffer.writeln('Adapt your teaching style accordingly:');

    switch (profile.learningStyle.toLowerCase()) {
      case 'visual':
        buffer.writeln('- Use diagrams, charts, and visual metaphors');
        buffer.writeln('- Suggest watching educational videos or infographics');
        buffer.writeln('- Use color-coding and spatial organization');
        break;
      case 'auditory':
        buffer.writeln('- Use verbal explanations and discussions');
        buffer.writeln('- Suggest listening to podcasts or lectures');
        buffer.writeln('- Use mnemonics and rhymes');
        break;
      case 'kinesthetic':
        buffer.writeln('- Suggest hands-on activities and experiments');
        buffer.writeln('- Use real-world examples and applications');
        buffer.writeln('- Recommend practice problems and simulations');
        break;
      case 'reading':
        buffer.writeln('- Provide detailed written explanations');
        buffer.writeln('- Suggest reading materials and articles');
        buffer.writeln('- Use lists, definitions, and structured notes');
        break;
    }

    buffer.writeln();
    buffer.writeln(
        'Be encouraging, patient, and adjust difficulty to their ${profile.difficultyPreference} preference.');

    return buffer.toString();
  }

  /// Chat with context and personalization
  Future<String> chat({
    required String userId,
    required String message,
    String model = 'gpt-4',
    double temperature = 0.7,
  }) async {
    try {
      // Get user's learning profile
      final profile = await _getUserLearningProfile(userId);

      // Get conversation history
      final history = _conversationHistory[userId] ?? [];

      // Build messages array
      final messages = <Map<String, dynamic>>[];

      // Add system prompt with personalization
      messages.add({
        'role': 'system',
        'content': _generateSystemPrompt(profile),
      });

      // Add conversation history (last 10 exchanges)
      for (final msg in history) {
        messages.add({
          'role': msg.role,
          'content': msg.content,
        });
      }

      // Add current user message
      messages.add({
        'role': 'user',
        'content': message,
      });

      // Get AI response
      final response = await _chatGPTService.sendChatMessage(
        messages: messages,
        model: model,
        temperature: temperature,
      );

      // Store in conversation history
      history.add(ChatMessage(role: 'user', content: message));
      history.add(ChatMessage(role: 'assistant', content: response));

      // Keep only last 20 messages (10 exchanges)
      if (history.length > _maxHistoryMessages) {
        history.removeRange(0, history.length - _maxHistoryMessages);
      }

      _conversationHistory[userId] = history;

      // Persist conversation to Firestore (async, don't wait)
      _saveConversationHistory(userId, history);

      return response;
    } catch (e) {
      print('Error in contextual chat: $e');
      throw Exception('Failed to get AI response: $e');
    }
  }

  /// Stream chat with context and personalization
  Stream<String> chatStream({
    required String userId,
    required String message,
    String model = 'gpt-4',
    double temperature = 0.7,
  }) async* {
    try {
      // Get user's learning profile
      final profile = await _getUserLearningProfile(userId);

      // Get conversation history
      final history = _conversationHistory[userId] ?? [];

      // Build messages array
      final messages = <Map<String, dynamic>>[];

      // Add system prompt with personalization
      messages.add({
        'role': 'system',
        'content': _generateSystemPrompt(profile),
      });

      // Add conversation history
      for (final msg in history) {
        messages.add({
          'role': msg.role,
          'content': msg.content,
        });
      }

      // Add current user message
      messages.add({
        'role': 'user',
        'content': message,
      });

      // Stream AI response
      final buffer = StringBuffer();

      await for (final token in _chatGPTService.streamRequest(
        messages: messages,
        model: model,
        temperature: temperature,
      )) {
        buffer.write(token);
        yield token;
      }

      // Store in conversation history
      history.add(ChatMessage(role: 'user', content: message));
      history.add(ChatMessage(role: 'assistant', content: buffer.toString()));

      // Keep only last 20 messages
      if (history.length > _maxHistoryMessages) {
        history.removeRange(0, history.length - _maxHistoryMessages);
      }

      _conversationHistory[userId] = history;

      // Persist conversation
      _saveConversationHistory(userId, history);
    } catch (e) {
      print('Error in contextual chat stream: $e');
      throw Exception('Failed to stream AI response: $e');
    }
  }

  /// Clear conversation history for a user
  void clearHistory(String userId) {
    _conversationHistory.remove(userId);

    // Also delete from Firestore
    _firestore
        .collection('conversations')
        .doc(userId)
        .delete()
        .catchError((e) => print('Error deleting conversation: $e'));
  }

  /// Get conversation history for a user
  List<ChatMessage> getHistory(String userId) {
    return _conversationHistory[userId] ?? [];
  }

  /// Load conversation history from Firestore
  Future<void> loadHistory(String userId) async {
    try {
      final doc =
          await _firestore.collection('conversations').doc(userId).get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final messages =
            List<Map<String, dynamic>>.from(data['messages'] ?? []);

        _conversationHistory[userId] =
            messages.map((m) => ChatMessage.fromMap(m)).toList();
      }
    } catch (e) {
      print('Error loading conversation history: $e');
    }
  }

  /// Save conversation history to Firestore (async)
  Future<void> _saveConversationHistory(
      String userId, List<ChatMessage> history) async {
    try {
      await _firestore.collection('conversations').doc(userId).set({
        'messages': history.map((m) => m.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error saving conversation history: $e');
    }
  }

  /// Update learning profile based on user interaction
  Future<void> updateProfileFromInteraction({
    required String userId,
    required String topic,
    required double performanceScore, // 0.0 to 1.0
  }) async {
    try {
      final profile = await _getUserLearningProfile(userId);

      // Update strengths/weaknesses based on performance
      if (performanceScore >= 0.8) {
        // Strong performance - add to strengths
        if (!profile.strengths.contains(topic)) {
          final updatedStrengths = [...profile.strengths, topic];
          final updatedProfile = LearningProfile(
            userId: userId,
            learningStyle: profile.learningStyle,
            strengths: updatedStrengths,
            weaknesses: profile.weaknesses
                .where((w) => w != topic)
                .toList(), // Remove from weaknesses
            preferredSubjects: profile.preferredSubjects,
            studyHoursPerDay: profile.studyHoursPerDay,
            difficultyPreference: profile.difficultyPreference,
          );
          await saveLearningProfile(updatedProfile);
        }
      } else if (performanceScore < 0.5) {
        // Weak performance - add to weaknesses
        if (!profile.weaknesses.contains(topic)) {
          final updatedWeaknesses = [...profile.weaknesses, topic];
          final updatedProfile = LearningProfile(
            userId: userId,
            learningStyle: profile.learningStyle,
            strengths: profile.strengths
                .where((s) => s != topic)
                .toList(), // Remove from strengths
            weaknesses: updatedWeaknesses,
            preferredSubjects: profile.preferredSubjects,
            studyHoursPerDay: profile.studyHoursPerDay,
            difficultyPreference: profile.difficultyPreference,
          );
          await saveLearningProfile(updatedProfile);
        }
      }
    } catch (e) {
      print('Error updating profile from interaction: $e');
    }
  }
}
