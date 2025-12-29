/// User Intent Detection
/// Determines what the user is trying to achieve with their message
enum UserIntent {
  /// Asking a direct question (What is X? How does Y work?)
  askingQuestion,

  /// Seeking clarification on previous answer
  seekingClarification,

  /// Requesting practice problems or exercises
  practiceRequest,

  /// Needs examples to understand concept
  needsExamples,

  /// Changing to a new topic
  topicChange,

  /// Showing frustration or difficulty
  frustrationDetected,

  /// Showing mastery/understanding
  mastery,

  /// Making casual conversation
  casualChat,

  /// Requesting step-by-step explanation
  stepByStepRequest,

  /// Asking for verification of their understanding
  verificationRequest,
}

/// Intent Detector
/// Analyzes user messages to detect intent
class IntentDetector {
  /// Detect intent from a message
  UserIntent detectIntent(String message, {List<String>? recentMessages}) {
    final lowercaseMessage = message.toLowerCase().trim();

    // Frustration detection (highest priority)
    if (_detectFrustration(lowercaseMessage)) {
      return UserIntent.frustrationDetected;
    }

    // Mastery detection
    if (_detectMastery(lowercaseMessage)) {
      return UserIntent.mastery;
    }

    // Practice request
    if (_detectPracticeRequest(lowercaseMessage)) {
      return UserIntent.practiceRequest;
    }

    // Clarification request
    if (_detectClarificationRequest(lowercaseMessage)) {
      return UserIntent.seekingClarification;
    }

    // Example request
    if (_detectExampleRequest(lowercaseMessage)) {
      return UserIntent.needsExamples;
    }

    // Step-by-step request
    if (_detectStepByStepRequest(lowercaseMessage)) {
      return UserIntent.stepByStepRequest;
    }

    // Verification request
    if (_detectVerificationRequest(lowercaseMessage)) {
      return UserIntent.verificationRequest;
    }

    // Topic change (check if message seems to introduce new topic)
    if (_detectTopicChange(lowercaseMessage, recentMessages)) {
      return UserIntent.topicChange;
    }

    // Casual chat
    if (_detectCasualChat(lowercaseMessage)) {
      return UserIntent.casualChat;
    }

    // Default: asking a question
    return UserIntent.askingQuestion;
  }

  /// Get confidence level for the detected intent (0.0 to 1.0)
  double getConfidence(String message, UserIntent intent) {
    // Simple confidence scoring - would be more sophisticated with ML
    final lowercaseMessage = message.toLowerCase();

    switch (intent) {
      case UserIntent.frustrationDetected:
        return _countMatches(lowercaseMessage, _frustrationPhrases) * 0.3;
      case UserIntent.mastery:
        return _countMatches(lowercaseMessage, _masteryPhrases) * 0.3;
      case UserIntent.practiceRequest:
        return _countMatches(lowercaseMessage, _practicePhrases) * 0.25;
      case UserIntent.seekingClarification:
        return _countMatches(lowercaseMessage, _clarificationPhrases) * 0.2;
      case UserIntent.needsExamples:
        return _countMatches(lowercaseMessage, _examplePhrases) * 0.2;
      default:
        return 0.5; // Medium confidence for other intents
    }
  }

  // Private detection methods

  bool _detectFrustration(String message) {
    return _frustrationPhrases.any((phrase) => message.contains(phrase));
  }

  bool _detectMastery(String message) {
    return _masteryPhrases.any((phrase) => message.contains(phrase));
  }

  bool _detectPracticeRequest(String message) {
    return _practicePhrases.any((phrase) => message.contains(phrase));
  }

  bool _detectClarificationRequest(String message) {
    return _clarificationPhrases.any((phrase) => message.contains(phrase));
  }

  bool _detectExampleRequest(String message) {
    return _examplePhrases.any((phrase) => message.contains(phrase));
  }

  bool _detectStepByStepRequest(String message) {
    return _stepByStepPhrases.any((phrase) => message.contains(phrase));
  }

  bool _detectVerificationRequest(String message) {
    return _verificationPhrases.any((phrase) => message.contains(phrase));
  }

  bool _detectTopicChange(String message, List<String>? recentMessages) {
    // Check for transition phrases
    final hasTransition =
        _topicChangePhrases.any((phrase) => message.contains(phrase));

    // If no recent messages, likely not a topic change
    if (recentMessages == null || recentMessages.isEmpty) {
      return hasTransition;
    }

    // Simple heuristic: if message is very different from recent ones
    // (would be better with embeddings/semantic similarity)
    return hasTransition;
  }

  bool _detectCasualChat(String message) {
    return _casualChatPhrases.any((phrase) => message.contains(phrase));
  }

  double _countMatches(String message, List<String> phrases) {
    int matches = 0;
    for (final phrase in phrases) {
      if (message.contains(phrase)) matches++;
    }
    return matches.clamp(0, phrases.length) / phrases.length;
  }

  // Phrase patterns for detection

  static const List<String> _frustrationPhrases = [
    'don\'t understand',
    'confused',
    'not clear',
    'hard to',
    'difficult',
    'too hard',
    'help me',
    'i don\'t get',
    'makes no sense',
    'still confused',
    'not making sense',
  ];

  static const List<String> _masteryPhrases = [
    'got it',
    'makes sense',
    'i understand',
    'clear now',
    'thank you',
    'thanks',
    'perfect',
    'excellent',
    'i see',
    'ah i get it',
    'that helps',
    'understood',
  ];

  static const List<String> _practicePhrases = [
    'practice',
    'exercise',
    'problem',
    'quiz',
    'test',
    'give me',
    'more questions',
    'try solving',
    'work on',
  ];

  static const List<String> _clarificationPhrases = [
    'what do you mean',
    'can you explain',
    'clarify',
    'elaborate',
    'more detail',
    'don\'t follow',
    'what does',
    'rephrase',
    'say that again',
    'break it down',
  ];

  static const List<String> _examplePhrases = [
    'example',
    'show me',
    'for instance',
    'demonstrate',
    'sample',
    'illustration',
  ];

  static const List<String> _stepByStepPhrases = [
    'step by step',
    'walk me through',
    'how do i',
    'explain how',
    'process',
    'procedure',
    'guide me',
  ];

  static const List<String> _verificationPhrases = [
    'is this correct',
    'am i right',
    'check my',
    'verify',
    'is that right',
    'did i get',
    'correct me',
  ];

  static const List<String> _topicChangePhrases = [
    'now let\'s',
    'moving on',
    'next',
    'different topic',
    'another question',
    'what about',
    'change topic',
    'instead',
  ];

  static const List<String> _casualChatPhrases = [
    'hi',
    'hello',
    'how are you',
    'what\'s up',
    'good morning',
    'good evening',
    'bye',
    'goodbye',
    'see you',
  ];
}
