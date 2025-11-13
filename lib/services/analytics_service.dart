import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/usage_analytics.dart';
import '../models/conversation.dart';
import '../models/chat_message.dart';
import '../constants/ai_models_catalog.dart';
import '../utils/logger.dart';

/// Service for aggregating and analyzing usage analytics
class AnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Initialize the analytics service
  Future<void> initialize() async {
    try {
      Logger.info('Initializing AnalyticsService...');
      // Verify Firestore connection
      await _firestore.collection('analytics_events').limit(1).get();
      Logger.info('✅ AnalyticsService initialized successfully');
    } catch (e) {
      Logger.error('Error initializing AnalyticsService: $e');
      // Non-fatal error, continue anyway
    }
  }

  /// Get comprehensive analytics for a user within a date range
  Future<UsageAnalytics> getUserAnalytics({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      // Query conversations within date range
      final conversationsQuery = await _firestore
          .collection('conversations')
          .where('userId', isEqualTo: userId)
          .where('updatedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('updatedAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      final conversations = conversationsQuery.docs
          .map((doc) => Conversation.fromMap(doc.data()))
          .toList();

      // Aggregate totals
      int totalTokens = 0;
      double totalCost = 0.0;
      int messageCount = 0;
      final Map<String, int> tokensByModel = {};
      final Map<String, double> costByModel = {};
      final List<ConversationStats> topConversations = [];

      // Process each conversation
      for (final conv in conversations) {
        totalTokens += conv.totalTokens;
        totalCost += conv.totalCost;
        messageCount += conv.messageCount;

        // Track by model
        if (conv.selectedModelId != null) {
          tokensByModel[conv.selectedModelId!] =
              (tokensByModel[conv.selectedModelId!] ?? 0) + conv.totalTokens;
          costByModel[conv.selectedModelId!] =
              (costByModel[conv.selectedModelId!] ?? 0.0) + conv.totalCost;
        }

        // Add to top conversations list
        final model = conv.selectedModelId != null
            ? AIModelsCatalog.findById(conv.selectedModelId!)
            : null;

        topConversations.add(ConversationStats(
          conversationId: conv.id,
          title: conv.title,
          totalTokens: conv.totalTokens,
          totalCost: conv.totalCost,
          modelId: conv.selectedModelId,
          modelName: model?.name,
          messageCount: conv.messageCount,
          createdAt: conv.createdAt,
          lastUpdated: conv.updatedAt,
        ));
      }

      // Sort and limit top conversations by cost
      topConversations.sort((a, b) => b.totalCost.compareTo(a.totalCost));
      final limitedTopConversations = topConversations.take(10).toList();

      // Generate daily usage data
      final dailyUsage = await _generateDailyUsage(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      return UsageAnalytics(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
        totalTokens: totalTokens,
        totalCost: totalCost,
        conversationCount: conversations.length,
        messageCount: messageCount,
        tokensByModel: tokensByModel,
        costByModel: costByModel,
        dailyUsage: dailyUsage,
        topConversations: limitedTopConversations,
      );
    } catch (e) {
      Logger.error('Error getting user analytics: $e');
      // Return empty analytics on error
      return UsageAnalytics(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
        totalTokens: 0,
        totalCost: 0.0,
        conversationCount: 0,
        messageCount: 0,
        tokensByModel: {},
        costByModel: {},
        dailyUsage: [],
        topConversations: [],
      );
    }
  }

  /// Generate daily usage breakdown
  Future<List<DailyUsage>> _generateDailyUsage({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final dailyMap = <String, DailyUsage>{};

      // Initialize all days in range with zero values
      DateTime currentDate =
          DateTime(startDate.year, startDate.month, startDate.day);
      final end = DateTime(endDate.year, endDate.month, endDate.day);

      while (currentDate.isBefore(end) || currentDate.isAtSameMomentAs(end)) {
        final key = _dateKey(currentDate);
        dailyMap[key] = DailyUsage(
          date: currentDate,
          tokens: 0,
          cost: 0.0,
          messageCount: 0,
          modelUsage: {},
        );
        currentDate = currentDate.add(const Duration(days: 1));
      }

      // Query messages within date range
      final messagesQuery = await _firestore
          .collectionGroup('messages')
          .where('timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      // Aggregate by day
      for (final doc in messagesQuery.docs) {
        try {
          final message = ChatMessage.fromMap(doc.data());
          final messageDate = DateTime(
            message.timestamp.year,
            message.timestamp.month,
            message.timestamp.day,
          );
          final key = _dateKey(messageDate);

          if (dailyMap.containsKey(key)) {
            final existing = dailyMap[key]!;
            final tokens = message.tokenCount ?? 0;
            final cost = message.estimatedCost ?? 0.0;
            final modelId = message.modelId ?? 'unknown';

            final updatedModelUsage =
                Map<String, int>.from(existing.modelUsage);
            updatedModelUsage[modelId] =
                (updatedModelUsage[modelId] ?? 0) + tokens;

            dailyMap[key] = DailyUsage(
              date: messageDate,
              tokens: existing.tokens + tokens,
              cost: existing.cost + cost,
              messageCount: existing.messageCount + 1,
              modelUsage: updatedModelUsage,
            );
          }
        } catch (e) {
          Logger.error('Error processing message for daily usage: $e');
        }
      }

      // Convert to sorted list
      final dailyList = dailyMap.values.toList();
      dailyList.sort((a, b) => a.date.compareTo(b.date));
      return dailyList;
    } catch (e) {
      Logger.error('Error generating daily usage: $e');
      return [];
    }
  }

  /// Helper to generate date key
  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Get model comparison statistics
  Future<Map<String, dynamic>> getModelComparison(String userId) async {
    try {
      final analytics = await getUserAnalytics(
        userId: userId,
        startDate: AnalyticsPeriod.all.startDate,
        endDate: AnalyticsPeriod.all.endDate,
      );

      final models = <String, Map<String, dynamic>>{};

      for (final modelId in analytics.tokensByModel.keys) {
        final model = AIModelsCatalog.findById(modelId);
        final tokens = analytics.tokensByModel[modelId] ?? 0;
        final cost = analytics.costByModel[modelId] ?? 0.0;

        models[modelId] = {
          'modelId': modelId,
          'modelName': model?.name ?? 'Unknown',
          'tokens': tokens,
          'cost': cost,
          'percentage': analytics.totalTokens > 0
              ? (tokens / analytics.totalTokens * 100)
              : 0.0,
          'avgCostPer1KTokens': tokens > 0 ? (cost / tokens * 1000) : 0.0,
        };
      }

      return {
        'models': models,
        'totalModels': models.length,
        'mostUsed': analytics.mostUsedModel,
        'mostExpensive': analytics.mostExpensiveModel,
      };
    } catch (e) {
      Logger.error('Error getting model comparison: $e');
      return {
        'models': {},
        'totalModels': 0,
        'mostUsed': null,
        'mostExpensive': null,
      };
    }
  }

  /// Get usage trends for specified number of days
  Future<List<DailyUsage>> getUsageTrends(String userId, int days) async {
    try {
      final endDate = DateTime.now();
      final startDate = endDate.subtract(Duration(days: days));

      final analytics = await getUserAnalytics(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      return analytics.dailyUsage;
    } catch (e) {
      Logger.error('Error getting usage trends: $e');
      return [];
    }
  }

  /// Get top conversations sorted by specified metric
  Future<List<ConversationStats>> getTopConversations(
    String userId, {
    String sortBy = 'cost',
    int limit = 10,
  }) async {
    try {
      final analytics = await getUserAnalytics(
        userId: userId,
        startDate: AnalyticsPeriod.all.startDate,
        endDate: AnalyticsPeriod.all.endDate,
      );

      final conversations =
          List<ConversationStats>.from(analytics.topConversations);

      // Sort based on criteria
      switch (sortBy) {
        case 'tokens':
          conversations.sort((a, b) => b.totalTokens.compareTo(a.totalTokens));
          break;
        case 'messages':
          conversations
              .sort((a, b) => b.messageCount.compareTo(a.messageCount));
          break;
        case 'cost':
        default:
          conversations.sort((a, b) => b.totalCost.compareTo(a.totalCost));
      }

      return conversations.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting top conversations: $e');
      return [];
    }
  }

  /// Export analytics to CSV format
  Future<String> exportToCSV(UsageAnalytics analytics) async {
    try {
      final buffer = StringBuffer();

      // Header
      buffer.writeln('Analytics Report');
      buffer.writeln(
          'Period: ${_formatDate(analytics.startDate)} - ${_formatDate(analytics.endDate)}');
      buffer.writeln('User ID: ${analytics.userId}');
      buffer.writeln('');

      // Summary
      buffer.writeln('Summary');
      buffer.writeln('Total Tokens,Total Cost,Conversations,Messages');
      buffer.writeln(
          '${analytics.totalTokens},\$${analytics.totalCost.toStringAsFixed(2)},${analytics.conversationCount},${analytics.messageCount}');
      buffer.writeln('');

      // Model breakdown
      buffer.writeln('Usage by Model');
      buffer.writeln('Model ID,Model Name,Tokens,Cost');
      for (final entry in analytics.tokensByModel.entries) {
        final model = AIModelsCatalog.findById(entry.key);
        final cost = analytics.costByModel[entry.key] ?? 0.0;
        buffer.writeln(
            '${entry.key},${model?.name ?? "Unknown"},${entry.value},\$${cost.toStringAsFixed(4)}');
      }
      buffer.writeln('');

      // Daily usage
      buffer.writeln('Daily Usage');
      buffer.writeln('Date,Tokens,Cost,Messages');
      for (final day in analytics.dailyUsage) {
        buffer.writeln(
            '${_formatDate(day.date)},${day.tokens},\$${day.cost.toStringAsFixed(4)},${day.messageCount}');
      }
      buffer.writeln('');

      // Top conversations
      buffer.writeln('Top Conversations');
      buffer.writeln('Title,Tokens,Cost,Messages,Model');
      for (final conv in analytics.topConversations) {
        buffer.writeln(
            '${conv.title},${conv.totalTokens},\$${conv.totalCost.toStringAsFixed(4)},${conv.messageCount},${conv.modelName ?? "Unknown"}');
      }

      return buffer.toString();
    } catch (e) {
      Logger.error('Error exporting to CSV: $e');
      return '';
    }
  }

  /// Format date for display
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Get analytics summary for quick display
  Future<Map<String, dynamic>> getAnalyticsSummary(String userId) async {
    try {
      final analytics = await getUserAnalytics(
        userId: userId,
        startDate: AnalyticsPeriod.month.startDate,
        endDate: AnalyticsPeriod.month.endDate,
      );

      return {
        'totalTokens': analytics.totalTokens,
        'totalCost': analytics.totalCost,
        'conversationCount': analytics.conversationCount,
        'messageCount': analytics.messageCount,
        'averageCostPerConversation': analytics.averageCostPerConversation,
        'averageTokensPerConversation': analytics.averageTokensPerConversation,
        'mostUsedModel': analytics.mostUsedModel,
        'mostExpensiveModel': analytics.mostExpensiveModel,
      };
    } catch (e) {
      Logger.error('Error getting analytics summary: $e');
      return {
        'totalTokens': 0,
        'totalCost': 0.0,
        'conversationCount': 0,
        'messageCount': 0,
      };
    }
  }

  /// Log a generic event for analytics tracking
  Future<void> logEvent({
    required String eventName,
    Map<String, dynamic>? parameters,
  }) async {
    try {
      Logger.info(
          'Analytics event: $eventName ${parameters != null ? "with params: $parameters" : ""}');

      // Store event in Firestore for custom analytics
      await _firestore.collection('analytics_events').add({
        'eventName': eventName,
        'parameters': parameters ?? {},
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error logging event: $e');
      // Fail silently - analytics errors shouldn't break the app
    }
  }

  /// Log exam completion event
  Future<void> logExamCompleted({
    required String examId,
    required String examTitle,
    required int score,
    required int totalQuestions,
    required int correctAnswers,
    required Duration duration,
    String? subject,
    String? difficulty,
  }) async {
    try {
      await logEvent(
        eventName: 'exam_completed',
        parameters: {
          'exam_id': examId,
          'exam_title': examTitle,
          'score': score,
          'total_questions': totalQuestions,
          'correct_answers': correctAnswers,
          'duration_seconds': duration.inSeconds,
          'subject': subject,
          'difficulty': difficulty,
          'accuracy':
              totalQuestions > 0 ? (correctAnswers / totalQuestions * 100) : 0,
        },
      );

      Logger.info('Exam completed: $examTitle - Score: $score/$totalQuestions');
    } catch (e) {
      Logger.error('Error logging exam completion: $e');
    }
  }
}
