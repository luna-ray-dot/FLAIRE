import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/analytics/learning_patterns.dart';
import '../../models/conversation.dart';
import '../../models/chat_message.dart';

class LearningPatternAnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Main method: Analyze learning patterns for a user
  Future<LearningPatterns> analyzeLearningPatterns(
    String userId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      debugPrint('Analyzing learning patterns for user: $userId');

      // Set default date range if not provided (last 30 days)
      endDate ??= DateTime.now();
      startDate ??= endDate.subtract(const Duration(days: 30));

      // Fetch conversations in date range
      final conversations =
          await _fetchConversations(userId, startDate, endDate);

      if (conversations.isEmpty) {
        debugPrint('No conversations found for user $userId in date range');
        return _createEmptyPatterns(userId);
      }

      debugPrint('Found ${conversations.length} conversations to analyze');

      // Fetch all messages for these conversations
      final allMessages = await _fetchAllMessages(conversations);
      debugPrint('Fetched ${allMessages.length} total messages');

      // Perform various analyses
      final hourlyDistribution = _analyzeHourlyDistribution(conversations);
      final dayDistribution = _analyzeDayOfWeekDistribution(conversations);
      final performanceByHour =
          _analyzePerformanceByHour(conversations, allMessages);
      final optimalHours = _findOptimalStudyHours(performanceByHour);
      final velocity = _calculateLearningVelocity(conversations);
      final velocityTrend =
          _buildVelocityTrend(conversations, startDate, endDate);
      final cognitiveLoad = _calculateCognitiveLoad(conversations, allMessages);
      final overloadPeriods =
          _identifyOverloadPeriods(conversations, allMessages);
      final subjectProfiles = _analyzeSubjectDifficulty(conversations);

      // Generate recommendations
      final timingRecs =
          _generateTimingRecommendations(performanceByHour, optimalHours);
      final paceRecs = _generatePaceRecommendations(velocity, cognitiveLoad);

      // Build final model
      return LearningPatterns(
        hourlyStudyDistribution: hourlyDistribution,
        dayOfWeekDistribution: dayDistribution,
        averageSessionDuration: _calculateAverageSessionDuration(conversations),
        totalSessions: conversations.length,
        performanceByHour: performanceByHour,
        optimalStudyStartHour: optimalHours['start']!,
        optimalStudyEndHour: optimalHours['end']!,
        topicMasteryRate:
            _calculateTopicMasteryRate(conversations, allMessages),
        overallLearningVelocity: velocity,
        velocityTrend: velocityTrend,
        averageTokensPerSession: _calculateAverageTokens(conversations),
        averageMessagesPerSession:
            _calculateAverageMessages(allMessages, conversations.length),
        cognitiveLoadScore: cognitiveLoad,
        overloadRiskPeriods: overloadPeriods,
        subjectProfiles: subjectProfiles,
        timingRecommendations: timingRecs,
        paceRecommendations: paceRecs,
        analyzedAt: DateTime.now(),
        dataPointsAnalyzed: conversations.length,
        userId: userId,
      );
    } catch (e, stackTrace) {
      debugPrint('Error analyzing learning patterns: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Fetch conversations for user in date range
  Future<List<Conversation>> _fetchConversations(
    String userId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final snapshot = await _firestore
        .collection('conversations')
        .where('userId', isEqualTo: userId)
        .where('createdAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => Conversation.fromMap(doc.data()))
        .toList();
  }

  /// Fetch all messages for given conversations
  Future<List<ChatMessage>> _fetchAllMessages(
      List<Conversation> conversations) async {
    final List<ChatMessage> allMessages = [];

    for (final conversation in conversations) {
      final messagesSnapshot = await _firestore
          .collection('conversations')
          .doc(conversation.id)
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .get();

      final messages = messagesSnapshot.docs
          .map((doc) => ChatMessage.fromMap(doc.data()))
          .toList();

      allMessages.addAll(messages);
    }

    return allMessages;
  }

  /// Analyze hourly distribution of study time
  Map<int, double> _analyzeHourlyDistribution(
      List<Conversation> conversations) {
    final Map<int, int> hourCounts = {};
    int totalSessions = conversations.length;

    for (final conv in conversations) {
      final hour = conv.createdAt.hour;
      hourCounts[hour] = (hourCounts[hour] ?? 0) + 1;
    }

    // Convert to percentages
    return hourCounts.map((hour, hourCount) {
      return MapEntry(hour, (hourCount / totalSessions) * 100);
    });
  }

  /// Calculate topic mastery rate from conversation patterns
  Map<String, double> _calculateTopicMasteryRate(
    List<Conversation> conversations,
    List<ChatMessage> allMessages,
  ) {
    final Map<String, List<double>> topicScores = {};

    for (final conv in conversations) {
      // Extract topic from conversation title or first message
      final topic = _extractTopic(conv, allMessages);

      // Calculate mastery score based on multiple factors
      final convMessages =
          allMessages.where((m) => m.conversationId == conv.id).toList();

      if (convMessages.isEmpty) continue;

      // Factor 1: Message quality (longer messages = better understanding)
      final avgMessageLength = convMessages.fold<int>(
            0,
            (total, m) => total + m.content.length,
          ) /
          convMessages.length;
      final qualityScore = (avgMessageLength / 200).clamp(0.0, 1.0);

      // Factor 2: Conversation depth (more exchanges = better mastery)
      final depthScore = (convMessages.length / 20).clamp(0.0, 1.0);

      // Factor 3: Token efficiency (lower tokens per message = clearer understanding)
      final avgTokensPerMessage = conv.totalTokens / convMessages.length;
      final efficiencyScore = 1 - (avgTokensPerMessage / 500).clamp(0.0, 1.0);

      // Combined mastery score (0-1)
      final masteryScore = (qualityScore + depthScore + efficiencyScore) / 3;

      topicScores.putIfAbsent(topic, () => []).add(masteryScore);
    }

    // Average scores per topic and convert to percentage
    return topicScores.map((topic, scores) {
      final avgScore = scores.reduce((a, b) => a + b) / scores.length;
      return MapEntry(topic, avgScore * 100);
    });
  }

  /// Extract topic from conversation
  String _extractTopic(Conversation conv, List<ChatMessage> allMessages) {
    // Try to extract from title
    if (conv.title.isNotEmpty && conv.title != 'New Conversation') {
      // Get first significant word (skip common words)
      final words = conv.title.split(' ');
      final significantWords = words.where((w) =>
          w.length > 3 && !['with', 'about', 'help'].contains(w.toLowerCase()));
      if (significantWords.isNotEmpty) {
        return significantWords.first;
      }
    }

    // Fallback: extract from first user message
    final firstMessage = allMessages
        .where((m) => m.conversationId == conv.id && m.isUser)
        .firstOrNull;

    if (firstMessage != null) {
      final words = firstMessage.content.split(' ');
      // Get first noun-like word (capitalized or > 4 chars)
      for (final word in words) {
        if (word.length > 4 ||
            (word.length > 2 && word[0].toUpperCase() == word[0])) {
          return word;
        }
      }
    }

    return 'General';
  }

  /// Analyze day of week distribution
  Map<String, int> _analyzeDayOfWeekDistribution(
      List<Conversation> conversations) {
    final Map<String, int> dayMinutes = {
      'Monday': 0,
      'Tuesday': 0,
      'Wednesday': 0,
      'Thursday': 0,
      'Friday': 0,
      'Saturday': 0,
      'Sunday': 0,
    };

    final weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];

    for (final conv in conversations) {
      final dayOfWeek = weekdays[conv.createdAt.weekday - 1];
      final duration = _estimateConversationDuration(conv);
      dayMinutes[dayOfWeek] = (dayMinutes[dayOfWeek] ?? 0) + duration;
    }

    return dayMinutes;
  }

  /// Analyze performance by hour (simple heuristic based on message quality)
  Map<int, double> _analyzePerformanceByHour(
    List<Conversation> conversations,
    List<ChatMessage> allMessages,
  ) {
    final Map<int, List<double>> hourPerformances = {};

    for (final conv in conversations) {
      final hour = conv.createdAt.hour;

      // Simple performance metric: ratio of long/thoughtful messages
      // (messages > 100 chars indicate engagement)
      final convMessages =
          allMessages.where((m) => m.conversationId == conv.id).toList();
      if (convMessages.isEmpty) continue;

      final thoughtfulMessages =
          convMessages.where((m) => m.content.length > 100).length;
      final performance = thoughtfulMessages / convMessages.length;

      hourPerformances.putIfAbsent(hour, () => []).add(performance);
    }

    // Average performance per hour
    return hourPerformances.map((hour, performances) {
      final avgPerformance =
          performances.reduce((a, b) => a + b) / performances.length;
      return MapEntry(hour, avgPerformance);
    });
  }

  /// Find optimal study hours
  Map<String, int> _findOptimalStudyHours(Map<int, double> performanceByHour) {
    if (performanceByHour.isEmpty) {
      return {'start': 9, 'end': 17}; // Default to 9 AM - 5 PM
    }

    // Find hour with best performance
    int bestHour = performanceByHour.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    // Find window around best hour with good performance (>= 70%)
    int startHour = bestHour;
    int endHour = bestHour;

    // Expand window backwards
    for (int h = bestHour - 1; h >= 0; h--) {
      if ((performanceByHour[h] ?? 0) >= 0.7) {
        startHour = h;
      } else {
        break;
      }
    }

    // Expand window forwards
    for (int h = bestHour + 1; h < 24; h++) {
      if ((performanceByHour[h] ?? 0) >= 0.7) {
        endHour = h;
      } else {
        break;
      }
    }

    return {'start': startHour, 'end': endHour};
  }

  /// Calculate learning velocity (conversations per week as proxy)
  double _calculateLearningVelocity(List<Conversation> conversations) {
    if (conversations.isEmpty) return 0.0;

    final now = DateTime.now();
    final oneWeekAgo = now.subtract(const Duration(days: 7));

    final recentConversations = conversations
        .where(
          (c) => c.createdAt.isAfter(oneWeekAgo),
        )
        .length;

    return recentConversations.toDouble();
  }

  /// Build velocity trend over time
  List<VelocityDataPoint> _buildVelocityTrend(
    List<Conversation> conversations,
    DateTime startDate,
    DateTime endDate,
  ) {
    final List<VelocityDataPoint> trend = [];

    // Group by week
    final DateTime current = startDate;
    while (current.isBefore(endDate)) {
      final weekStart = current;
      final weekEnd = current.add(const Duration(days: 7));

      final weekConversations = conversations
          .where((c) =>
              c.createdAt.isAfter(weekStart) && c.createdAt.isBefore(weekEnd))
          .toList();

      final studyMinutes = weekConversations.fold<int>(
        0,
        (total, conv) => total + _estimateConversationDuration(conv),
      );

      final velocity = studyMinutes > 0
          ? (weekConversations.length / (studyMinutes / 60))
          : 0.0;

      trend.add(VelocityDataPoint(
        date: weekStart,
        topicsMastered: weekConversations.length.toDouble(),
        studyMinutes: studyMinutes,
        velocity: velocity,
      ));

      current.add(const Duration(days: 7));
    }

    return trend;
  }

  /// Calculate cognitive load score
  double _calculateCognitiveLoad(
    List<Conversation> conversations,
    List<ChatMessage> allMessages,
  ) {
    if (conversations.isEmpty) return 0.0;

    double totalLoad = 0.0;

    for (final conv in conversations) {
      final convMessages =
          allMessages.where((m) => m.conversationId == conv.id).toList();
      if (convMessages.isEmpty) continue;

      final duration = _estimateConversationDuration(conv);

      // Multi-factor cognitive load
      double loadScore = 0;

      // Factor 1: Session duration (longer = higher load)
      final durationFactor = (duration / 60) * 20;

      // Factor 2: Message density (messages per minute)
      final densityFactor = convMessages.isNotEmpty
          ? (convMessages.length / duration.clamp(1, double.infinity)) * 15
          : 0;

      // Factor 3: Token usage (complex questions = higher load)
      final totalTokens = conv.totalTokens;
      final tokenFactor = (totalTokens / 1000) * 10;

      // Factor 4: Message length variance (consistent = lower load)
      final avgLength = convMessages.isEmpty
          ? 0.0
          : convMessages.fold<int>(0, (total, m) => total + m.content.length) /
              convMessages.length.toDouble();
      final variance = convMessages.isEmpty
          ? 0.0
          : convMessages.fold<double>(0, (total, m) {
                final diff = m.content.length - avgLength;
                return total + (diff * diff);
              }) /
              convMessages.length.toDouble();
      final varianceFactor = (variance / 10000) * 5;

      loadScore = durationFactor + densityFactor + tokenFactor + varianceFactor;
      totalLoad += loadScore.clamp(0, 100);
    }

    return (totalLoad / conversations.length).clamp(0, 100);
  }

  /// Identify periods of cognitive overload
  List<String> _identifyOverloadPeriods(
    List<Conversation> conversations,
    List<ChatMessage> allMessages,
  ) {
    final List<String> overloadPeriods = [];

    for (final conv in conversations) {
      final convMessages =
          allMessages.where((m) => m.conversationId == conv.id).toList();
      if (convMessages.isEmpty) continue;

      final duration = _estimateConversationDuration(conv);
      final tokens = conv.totalTokens;

      // Overload criteria: >60 min session OR >3000 tokens OR >50 messages
      if (duration > 60 || tokens > 3000 || convMessages.length > 50) {
        overloadPeriods.add(conv.createdAt.toIso8601String());
      }
    }
    return overloadPeriods;
  }

  /// Analyze subject difficulty
  Map<String, SubjectDifficulty> _analyzeSubjectDifficulty(
    List<Conversation> conversations,
  ) {
    final Map<String, List<Conversation>> subjectGroups = {};

    // Group by subject/title (simplified)
    for (final conv in conversations) {
      final subject = conv.title.split(' ').first; // Simple subject extraction
      subjectGroups.putIfAbsent(subject, () => []).add(conv);
    }

    final Map<String, SubjectDifficulty> profiles = {};

    subjectGroups.forEach((subject, convs) {
      final avgDuration = convs.fold<int>(
              0, (total, c) => total + _estimateConversationDuration(c)) /
          convs.length;

      final avgTokens =
          convs.fold<int>(0, (total, c) => total + c.totalTokens) /
              convs.length;

      // Difficulty score based on time and token usage
      final difficultyScore =
          ((avgDuration / 30) * 50 + (avgTokens / 2000) * 50).clamp(0.0, 100.0);

      profiles[subject] = SubjectDifficulty(
        subject: subject,
        difficultyScore: difficultyScore,
        averageTimePerTopic: avgDuration.toDouble(),
        successRate: _calculateSuccessRate(convs),
        attemptsBeforeMastery: convs.length,
        difficultyLevel: SubjectDifficulty.getDifficultyLevel(difficultyScore),
      );
    });

    return profiles;
  }

  /// Calculate success rate based on conversation patterns
  double _calculateSuccessRate(List<Conversation> conversations) {
    if (conversations.isEmpty) return 0.0;

    // Success heuristic based on multiple factors
    int successfulSessions = 0;

    for (final conv in conversations) {
      final duration = _estimateConversationDuration(conv);
      final tokens = conv.totalTokens;

      // Consider a session successful if:
      // - Duration is reasonable (5-60 minutes)
      // - Token count suggests meaningful exchange (500-5000 tokens)
      // - Has meaningful message count (5-50 messages)
      final isReasonableDuration = duration >= 5 && duration <= 60;
      final isReasonableTokens = tokens >= 500 && tokens <= 5000;
      final isReasonableMessages =
          conv.messageCount >= 5 && conv.messageCount <= 50;

      if (isReasonableDuration && isReasonableTokens && isReasonableMessages) {
        successfulSessions++;
      }
    }

    return successfulSessions / conversations.length;
  }

  /// Generate timing recommendations
  List<String> _generateTimingRecommendations(
    Map<int, double> performanceByHour,
    Map<String, int> optimalHours,
  ) {
    final List<String> recommendations = [];
    final int startHour = optimalHours['start']!;
    final int endHour = optimalHours['end']!;

    recommendations.add(
        'Your peak performance is between ${_formatHour(startHour)} and ${_formatHour(endHour)}');

    if (startHour < 9) {
      recommendations.add(
          'You\'re an early bird! Morning study sessions work well for you.');
    } else if (startHour > 18) {
      recommendations.add(
          'You\'re a night owl! Evening study sessions are your strength.');
    } else {
      recommendations.add('Mid-day study sessions are optimal for you.');
    }

    // Find worst performing hours
    if (performanceByHour.isNotEmpty) {
      final worstHour = performanceByHour.entries
          .reduce((a, b) => a.value < b.value ? a : b)
          .key;
      recommendations.add(
          'Avoid studying around ${_formatHour(worstHour)} when your focus is lower.');
    }

    return recommendations;
  }

  /// Generate pace recommendations
  List<String> _generatePaceRecommendations(
    double velocity,
    double cognitiveLoad,
  ) {
    final List<String> recommendations = [];

    // Velocity recommendations
    if (velocity >= 7) {
      recommendations.add('Excellent pace! You\'re mastering topics quickly.');
    } else if (velocity >= 4) {
      recommendations.add('Good steady pace. Keep up the consistent learning.');
    } else if (velocity >= 2) {
      recommendations
          .add('Consider increasing study frequency for faster progress.');
    } else {
      recommendations.add('Try to study more regularly to build momentum.');
    }

    // Cognitive load recommendations
    if (cognitiveLoad >= 70) {
      recommendations.add(
          '⚠️ High cognitive load detected. Take more breaks and shorter sessions.');
      recommendations
          .add('Consider splitting complex topics into smaller chunks.');
    } else if (cognitiveLoad >= 40) {
      recommendations.add(
          'Your cognitive load is balanced. Maintain current session lengths.');
    } else {
      recommendations.add(
          'You have capacity for longer or more intensive study sessions.');
    }

    return recommendations;
  }

  /// Calculate average session duration
  double _calculateAverageSessionDuration(List<Conversation> conversations) {
    if (conversations.isEmpty) return 0.0;

    final totalMinutes = conversations.fold<int>(
      0,
      (total, conv) => total + _estimateConversationDuration(conv),
    );

    return totalMinutes / conversations.length;
  }

  /// Calculate average tokens per session
  double _calculateAverageTokens(List<Conversation> conversations) {
    if (conversations.isEmpty) return 0.0;

    final totalTokens = conversations.fold<int>(
      0,
      (total, conv) => total + conv.totalTokens,
    );

    return totalTokens / conversations.length;
  }

  /// Calculate average messages per session
  double _calculateAverageMessages(
      List<ChatMessage> messages, int sessionCount) {
    if (sessionCount == 0) return 0.0;
    return messages.length / sessionCount;
  }

  /// Estimate conversation duration (heuristic based on message timestamps)
  int _estimateConversationDuration(Conversation conversation) {
    // Simple heuristic: 5 minutes per conversation + 1 minute per 100 tokens
    final baseMinutes = 5;
    final tokenMinutes = (conversation.totalTokens / 100).ceil();
    return baseMinutes + tokenMinutes;
  }

  /// Format hour as 12-hour time
  String _formatHour(int hour) {
    if (hour == 0) return '12 AM';
    if (hour == 12) return '12 PM';
    if (hour < 12) return '$hour AM';
    return '${hour - 12} PM';
  }

  /// Create empty patterns for users with no data
  LearningPatterns _createEmptyPatterns(String userId) {
    return LearningPatterns(
      hourlyStudyDistribution: {},
      dayOfWeekDistribution: {},
      averageSessionDuration: 0.0,
      totalSessions: 0,
      performanceByHour: {},
      optimalStudyStartHour: 9,
      optimalStudyEndHour: 17,
      topicMasteryRate: {},
      overallLearningVelocity: 0.0,
      velocityTrend: [],
      averageTokensPerSession: 0.0,
      averageMessagesPerSession: 0.0,
      cognitiveLoadScore: 0.0,
      overloadRiskPeriods: [],
      subjectProfiles: {},
      timingRecommendations: [
        'Start learning to see personalized recommendations!'
      ],
      paceRecommendations: [
        'Complete some study sessions to analyze your pace.'
      ],
      analyzedAt: DateTime.now(),
      dataPointsAnalyzed: 0,
      userId: userId,
    );
  }
}
