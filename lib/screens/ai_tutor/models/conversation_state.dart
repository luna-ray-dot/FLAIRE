import 'package:flutter/foundation.dart';

/// 🧠 Conversation State Tracker
/// Tracks the semantic understanding of the conversation
/// Used for intelligent context building and proactive assistance
class ConversationState extends ChangeNotifier {
  // Default constructor
  ConversationState();

  // Current conversation topic
  String currentTopic = '';

  // Concepts covered in this conversation
  List<String> coveredConcepts = [];

  // Inferred user knowledge level
  String userKnowledgeLevel =
      'beginner'; // 'beginner', 'intermediate', 'advanced'

  // Topics the user is struggling with
  List<String> strugglingWith = [];

  // How deep we've gone into each topic (1-10 scale)
  Map<String, int> topicDepth = {};

  // Last time the topic changed
  DateTime lastTopicChange = DateTime.now();

  // Number of questions on current topic
  int questionsOnCurrentTopic = 0;

  // Indicators of struggle (confusion, repeated questions, etc.)
  int strugglingIndicators = 0;

  // Mastery scores for each topic (0-100)
  Map<String, double> masteryScore = {};

  // Conversation metadata
  String conversationId = '';
  DateTime startedAt = DateTime.now();
  int totalMessages = 0;

  // Context type and ID
  String contextType = 'none'; // 'none', 'subject', 'deck', 'document'
  String? contextId;
  String contextName = 'No context';

  /// Update state from a new message and AI response
  void updateFromMessage(String userMessage, String aiResponse) {
    totalMessages += 2;

    // Detect topic changes
    final newTopic = _detectTopic(userMessage);
    if (newTopic != null && newTopic != currentTopic) {
      lastTopicChange = DateTime.now();
      currentTopic = newTopic;
      questionsOnCurrentTopic = 1;

      // Add to covered concepts if new
      if (!coveredConcepts.contains(newTopic)) {
        coveredConcepts.add(newTopic);
      }
    } else if (newTopic == currentTopic) {
      questionsOnCurrentTopic++;
    }

    // Detect struggle indicators
    if (_detectConfusion(userMessage)) {
      strugglingIndicators++;
      if (!strugglingWith.contains(currentTopic) && currentTopic.isNotEmpty) {
        strugglingWith.add(currentTopic);
      }
    }

    // Detect mastery
    if (_detectMastery(userMessage, aiResponse)) {
      masteryScore[currentTopic] = (masteryScore[currentTopic] ?? 0) + 10;
      strugglingIndicators = 0; // Reset struggle indicators
    }

    // Update topic depth
    if (currentTopic.isNotEmpty) {
      topicDepth[currentTopic] = (topicDepth[currentTopic] ?? 0) + 1;
    }

    notifyListeners();
  }

  /// Check if we should suggest a new topic
  bool shouldSuggestNewTopic() {
    // After 30 minutes on same topic
    final timeSinceTopicChange = DateTime.now().difference(lastTopicChange);
    if (timeSinceTopicChange > const Duration(minutes: 30)) {
      return true;
    }

    // After 10+ questions on same topic with high mastery
    if (questionsOnCurrentTopic >= 10 &&
        (masteryScore[currentTopic] ?? 0) > 70) {
      return true;
    }

    return false;
  }

  /// Get next suggested topic based on learning path
  String getNextSuggestedTopic() {
    // This would ideally integrate with your subject/curriculum system
    // For now, return a placeholder
    return 'Next topic in your learning path';
  }

  /// Set context (subject, deck, or document)
  void setContext({
    required String type,
    String? id,
    required String name,
  }) {
    contextType = type;
    contextId = id;
    contextName = name;
    notifyListeners();
  }

  /// Clear context
  void clearContext() {
    contextType = 'none';
    contextId = null;
    contextName = 'No context';
    notifyListeners();
  }

  /// Reset the conversation state
  void reset({required String newConversationId}) {
    conversationId = newConversationId;
    currentTopic = '';
    coveredConcepts = [];
    userKnowledgeLevel = 'beginner';
    strugglingWith = [];
    topicDepth = {};
    lastTopicChange = DateTime.now();
    questionsOnCurrentTopic = 0;
    strugglingIndicators = 0;
    masteryScore = {};
    startedAt = DateTime.now();
    totalMessages = 0;
    notifyListeners();
  }

  // Private helper methods

  String? _detectTopic(String message) {
    // Simple topic detection - would be better with NLP
    final lowercaseMessage = message.toLowerCase();

    // Math topics
    if (lowercaseMessage.contains(RegExp(r'algebra|equation|polynomial'))) {
      return 'algebra';
    }
    if (lowercaseMessage.contains(RegExp(r'calculus|derivative|integral'))) {
      return 'calculus';
    }
    if (lowercaseMessage.contains(RegExp(r'geometry|triangle|angle'))) {
      return 'geometry';
    }

    // Science topics
    if (lowercaseMessage.contains(RegExp(r'physics|force|energy|motion'))) {
      return 'physics';
    }
    if (lowercaseMessage.contains(RegExp(r'chemistry|molecule|reaction'))) {
      return 'chemistry';
    }
    if (lowercaseMessage.contains(RegExp(r'biology|cell|organism'))) {
      return 'biology';
    }

    // Programming topics
    if (lowercaseMessage.contains(RegExp(r'python|java|javascript|code'))) {
      return 'programming';
    }

    return null; // No clear topic detected
  }

  bool _detectConfusion(String message) {
    final confusionPhrases = [
      'don\'t understand',
      'confused',
      'what does',
      'can you explain',
      'not clear',
      'hard to',
      'difficult',
      'help me',
      'i don\'t get',
    ];

    final lowercaseMessage = message.toLowerCase();
    return confusionPhrases.any((phrase) => lowercaseMessage.contains(phrase));
  }

  bool _detectMastery(String message, String response) {
    final masteryPhrases = [
      'got it',
      'makes sense',
      'i understand',
      'clear now',
      'thank you',
      'thanks',
      'perfect',
      'excellent',
    ];

    final lowercaseMessage = message.toLowerCase();
    return masteryPhrases.any((phrase) => lowercaseMessage.contains(phrase));
  }

  /// Convert to map for serialization
  Map<String, dynamic> toMap() {
    return {
      'conversationId': conversationId,
      'currentTopic': currentTopic,
      'coveredConcepts': coveredConcepts,
      'userKnowledgeLevel': userKnowledgeLevel,
      'strugglingWith': strugglingWith,
      'topicDepth': topicDepth,
      'lastTopicChange': lastTopicChange.toIso8601String(),
      'questionsOnCurrentTopic': questionsOnCurrentTopic,
      'strugglingIndicators': strugglingIndicators,
      'masteryScore': masteryScore,
      'startedAt': startedAt.toIso8601String(),
      'totalMessages': totalMessages,
      'contextType': contextType,
      'contextId': contextId,
      'contextName': contextName,
    };
  }

  /// Create from map
  factory ConversationState.fromMap(Map<String, dynamic> map) {
    final state = ConversationState();
    state.conversationId = map['conversationId'] ?? '';
    state.currentTopic = map['currentTopic'] ?? '';
    state.coveredConcepts = List<String>.from(map['coveredConcepts'] ?? []);
    state.userKnowledgeLevel = map['userKnowledgeLevel'] ?? 'beginner';
    state.strugglingWith = List<String>.from(map['strugglingWith'] ?? []);
    state.topicDepth = Map<String, int>.from(map['topicDepth'] ?? {});
    state.lastTopicChange = DateTime.parse(
      map['lastTopicChange'] ?? DateTime.now().toIso8601String(),
    );
    state.questionsOnCurrentTopic = map['questionsOnCurrentTopic'] ?? 0;
    state.strugglingIndicators = map['strugglingIndicators'] ?? 0;
    state.masteryScore = Map<String, double>.from(map['masteryScore'] ?? {});
    state.startedAt = DateTime.parse(
      map['startedAt'] ?? DateTime.now().toIso8601String(),
    );
    state.totalMessages = map['totalMessages'] ?? 0;
    state.contextType = map['contextType'] ?? 'none';
    state.contextId = map['contextId'];
    state.contextName = map['contextName'] ?? 'No context';
    return state;
  }
}
