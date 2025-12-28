import '../../models/chat_message.dart';
import '../../utils/logger.dart';

/// 🧠 Conversation Intelligence Service
/// Analyzes conversations to extract topics, generate suggestions, and track learning
class ConversationIntelligenceService {
  // Singleton pattern
  static final ConversationIntelligenceService _instance =
      ConversationIntelligenceService._internal();
  factory ConversationIntelligenceService() => _instance;
  ConversationIntelligenceService._internal();

  // Track current conversation state
  List<String> _extractedTopics = [];
  List<String> _smartSuggestions = [];
  int _questionCount = 0;
  int _conceptCount = 0;
  DateTime? _sessionStartTime;

  /// Extract topics from conversation messages
  List<String> extractTopics(List<ChatMessage> messages) {
    final Set<String> topics = {};

    for (var message in messages) {
      if (message.sender == MessageSender.user) {
        _questionCount++;

        // Extract topics using keyword matching
        final text = message.content.toLowerCase();

        // Mathematics topics
        if (text.contains(RegExp(
            r'(algebra|equation|calculus|geometry|trigonometry|derivative|integral)'))) {
          topics.add('Mathematics');
        }
        if (text.contains(RegExp(r'(matrix|vector|linear algebra)'))) {
          topics.add('Linear Algebra');
        }

        // Science topics
        if (text.contains(
            RegExp(r'(physics|force|energy|motion|velocity|acceleration)'))) {
          topics.add('Physics');
        }
        if (text
            .contains(RegExp(r'(chemistry|molecule|atom|reaction|compound)'))) {
          topics.add('Chemistry');
        }
        if (text.contains(RegExp(r'(biology|cell|DNA|organism|evolution)'))) {
          topics.add('Biology');
        }

        // Programming topics
        if (text.contains(
            RegExp(r'(programming|code|function|variable|algorithm|debug)'))) {
          topics.add('Programming');
        }
        if (text
            .contains(RegExp(r'(python|java|javascript|dart|flutter|react)'))) {
          topics.add('Software Development');
        }
        if (text.contains(RegExp(
            r'(machine learning|neural network|AI|deep learning|model)'))) {
          topics.add('AI/ML');
        }

        // Language topics
        if (text
            .contains(RegExp(r'(grammar|sentence|verb|noun|essay|writing)'))) {
          topics.add('Language');
        }

        // History topics
        if (text.contains(
            RegExp(r'(history|war|empire|civilization|revolution)'))) {
          topics.add('History');
        }

        // Business topics
        if (text.contains(
            RegExp(r'(business|marketing|finance|economics|trade)'))) {
          topics.add('Business');
        }
      } else {
        _conceptCount++;
      }
    }

    _extractedTopics = topics.toList();
    return _extractedTopics;
  }

  /// Generate smart follow-up suggestions based on conversation
  List<String> generateSmartSuggestions(List<ChatMessage> messages) {
    if (messages.isEmpty) {
      return [
        'Explain a concept',
        'Help me solve a problem',
        'Quiz me on a topic',
        'Summarize a YouTube video',
      ];
    }

    final lastMessage = messages.last;
    final lastUserMessage = messages.reversed.firstWhere(
      (m) => m.sender == MessageSender.user,
      orElse: () => lastMessage,
    );

    final text = lastUserMessage.content.toLowerCase();
    final suggestions = <String>[];

    // Context-aware suggestions based on last topic
    if (text.contains(RegExp(r'(explain|what is|define)'))) {
      suggestions.addAll([
        'Can you give me an example?',
        'How is this used in real life?',
        'What are the key concepts?',
      ]);
    } else if (text.contains(RegExp(r'(solve|calculate|compute)'))) {
      suggestions.addAll([
        'Can you show the steps?',
        'Explain the method used',
        'Give me a similar problem',
      ]);
    } else if (text.contains(RegExp(r'(how|why|when)'))) {
      suggestions.addAll([
        'Can you elaborate more?',
        'What are the implications?',
        'Show me an analogy',
      ]);
    } else if (text.contains('youtube') || text.contains('video')) {
      suggestions.addAll([
        'Summarize the key points',
        'Quiz me on the video',
        'Explain the main concepts',
      ]);
    } else if (text.contains(RegExp(r'(code|program|function)'))) {
      suggestions.addAll([
        'Explain this code',
        'How can I optimize this?',
        'Show me best practices',
      ]);
    } else {
      // General follow-up suggestions
      suggestions.addAll([
        'Give me more examples',
        'Test my understanding',
        'What should I learn next?',
        'Explain it differently',
      ]);
    }

    _smartSuggestions = suggestions.take(3).toList();
    return _smartSuggestions;
  }

  /// Get current session statistics
  Map<String, dynamic> getSessionStats() {
    final sessionTime = _sessionStartTime != null
        ? DateTime.now().difference(_sessionStartTime!).inMinutes
        : 0;

    return {
      'questions': _questionCount,
      'concepts': _conceptCount,
      'timeMinutes': sessionTime,
      'topics': _extractedTopics,
    };
  }

  /// Start a new study session
  void startSession() {
    _sessionStartTime = DateTime.now();
    _questionCount = 0;
    _conceptCount = 0;
    _extractedTopics = [];
    _smartSuggestions = [];
    Logger.info('📚 Study session started');
  }

  /// End current study session
  Map<String, dynamic> endSession() {
    final stats = getSessionStats();
    Logger.info('📚 Study session ended: $stats');

    _sessionStartTime = null;
    _questionCount = 0;
    _conceptCount = 0;
    _extractedTopics = [];
    _smartSuggestions = [];

    return stats;
  }

  /// Reset all data
  void reset() {
    _sessionStartTime = null;
    _questionCount = 0;
    _conceptCount = 0;
    _extractedTopics = [];
    _smartSuggestions = [];
  }

  /// Generate smart prompts based on message type
  String generateSmartPrompt(String userMessage) {
    final text = userMessage.toLowerCase();

    // Enhance prompts for better AI responses
    if (text.contains(RegExp(r'(explain|what is|define)'))) {
      return '$userMessage\n\nPlease explain using analogies and examples.';
    } else if (text.contains(RegExp(r'(solve|calculate)'))) {
      return '$userMessage\n\nPlease show step-by-step solution with explanations.';
    } else if (text.contains(RegExp(r'(code|program)'))) {
      return '$userMessage\n\nPlease provide code with detailed comments and best practices.';
    } else if (text.contains('why')) {
      return '$userMessage\n\nPlease explain the reasoning and underlying principles.';
    }

    return userMessage;
  }

  /// Check if message likely requires web search
  bool shouldTriggerWebSearch(String message) {
    final text = message.toLowerCase();
    return text.contains(RegExp(
      r'(latest|current|recent|news|today|2024|2025|search|find|lookup|what happened)',
    ));
  }

  /// Check if message is asking for image generation
  bool shouldTriggerImageGeneration(String message) {
    final text = message.toLowerCase();
    return text.contains(RegExp(
      r'(draw|create image|generate image|picture|illustration|visualize|render|design)',
    ));
  }

  /// Extract key concepts from AI response
  List<String> extractKeyConcepts(String aiResponse) {
    final concepts = <String>[];
    final lines = aiResponse.split('\n');

    for (var line in lines) {
      // Look for concept indicators
      if (line.contains(RegExp(r'(key concept|important|remember|note)'))) {
        concepts.add(line.trim());
      }
      // Look for numbered/bulleted concepts
      if (line.trim().startsWith(RegExp(r'(•|\d+\.|\-)'))) {
        concepts.add(line.trim());
      }
    }

    return concepts.take(5).toList();
  }
}
