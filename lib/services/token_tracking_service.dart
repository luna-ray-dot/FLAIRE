import '../models/chat_message.dart';
import '../constants/ai_models_catalog.dart';
import '../utils/token_counter.dart';
import '../utils/logger.dart';

/// Service for tracking token usage and costs in the background
/// No UI display - data stored for analytics only
class TokenTrackingService {
  TokenTrackingService._();
  static final TokenTrackingService instance = TokenTrackingService._();

  /// Calculate and attach token metadata to a message
  /// Returns updated message with token fields populated
  ChatMessage trackMessage({
    required ChatMessage message,
    required String? modelId,
  }) {
    try {
      // Estimate token count for message content
      final tokens = TokenCounter.estimateTokens(message.content);

      // Calculate cost if model is specified
      double? cost;
      if (modelId != null) {
        final model = AIModelsCatalog.findById(modelId);
        if (model != null) {
          // For user messages, it's input tokens
          // For AI messages, it's output tokens
          if (message.sender == MessageSender.user) {
            cost = model.calculateCost(inputTokens: tokens, outputTokens: 0);
          } else {
            cost = model.calculateCost(inputTokens: 0, outputTokens: tokens);
          }
        }
      }

      // Return message with tracking data attached
      return message.copyWith(
        tokenCount: tokens,
        modelId: modelId,
        estimatedCost: cost,
      );
    } catch (e) {
      Logger.error('Error tracking message tokens: $e');
      return message; // Return original message if tracking fails
    }
  }

  /// Calculate cumulative tokens for a conversation
  int calculateConversationTokens(List<ChatMessage> messages) {
    try {
      int total = 0;
      for (final message in messages) {
        if (message.tokenCount != null) {
          total += message.tokenCount!;
        } else {
          // Fallback to estimation if not pre-calculated
          total += TokenCounter.estimateTokens(message.content);
        }
      }
      return total;
    } catch (e) {
      Logger.error('Error calculating conversation tokens: $e');
      return 0;
    }
  }

  /// Calculate cumulative cost for a conversation
  double calculateConversationCost(List<ChatMessage> messages) {
    try {
      double total = 0.0;
      for (final message in messages) {
        if (message.estimatedCost != null) {
          total += message.estimatedCost!;
        }
      }
      return total;
    } catch (e) {
      Logger.error('Error calculating conversation cost: $e');
      return 0.0;
    }
  }

  /// Get usage statistics for a conversation
  Map<String, dynamic> getConversationStats({
    required List<ChatMessage> messages,
    required String? modelId,
  }) {
    try {
      final model = modelId != null ? AIModelsCatalog.findById(modelId) : null;

      int userTokens = 0;
      int aiTokens = 0;
      double totalCost = 0.0;

      for (final message in messages) {
        final tokens =
            message.tokenCount ?? TokenCounter.estimateTokens(message.content);

        if (message.sender == MessageSender.user) {
          userTokens += tokens;
        } else {
          aiTokens += tokens;
        }

        if (message.estimatedCost != null) {
          totalCost += message.estimatedCost!;
        }
      }

      final totalTokens = userTokens + aiTokens;

      return {
        'userTokens': userTokens,
        'aiTokens': aiTokens,
        'totalTokens': totalTokens,
        'totalCost': totalCost,
        'messageCount': messages.length,
        'modelId': modelId,
        'modelName': model?.name,
        'contextWindow': model?.contextWindow,
        'contextUsagePercent': model != null
            ? TokenCounter.calculateContextUsage(
                totalTokens, model.contextWindow)
            : null,
      };
    } catch (e) {
      Logger.error('Error getting conversation stats: $e');
      return {
        'userTokens': 0,
        'aiTokens': 0,
        'totalTokens': 0,
        'totalCost': 0.0,
        'messageCount': 0,
      };
    }
  }

  /// Check if conversation is approaching context limit
  bool isApproachingContextLimit({
    required List<ChatMessage> messages,
    required String? modelId,
    double threshold = 0.8, // 80% by default
  }) {
    try {
      if (modelId == null) return false;

      final model = AIModelsCatalog.findById(modelId);
      if (model == null) return false;

      final totalTokens = calculateConversationTokens(messages);
      final usagePercent = TokenCounter.calculateContextUsage(
        totalTokens,
        model.contextWindow,
      );

      return usagePercent >= (threshold * 100);
    } catch (e) {
      Logger.error('Error checking context limit: $e');
      return false;
    }
  }

  /// Get estimated cost for sending a message
  double estimateMessageCost({
    required String content,
    required String modelId,
    required bool isUserMessage,
  }) {
    try {
      final model = AIModelsCatalog.findById(modelId);
      if (model == null) return 0.0;

      final tokens = TokenCounter.estimateTokens(content);

      if (isUserMessage) {
        return model.calculateCost(inputTokens: tokens, outputTokens: 0);
      } else {
        return model.calculateCost(inputTokens: 0, outputTokens: tokens);
      }
    } catch (e) {
      Logger.error('Error estimating message cost: $e');
      return 0.0;
    }
  }

  /// Log usage data (for debugging/monitoring)
  void logUsageStats(Map<String, dynamic> stats) {
    Logger.info('📊 Conversation Usage Stats:');
    Logger.info('   Total Tokens: ${stats['totalTokens']}');
    Logger.info('   User Tokens: ${stats['userTokens']}');
    Logger.info('   AI Tokens: ${stats['aiTokens']}');
    Logger.info(
        '   Total Cost: \$${(stats['totalCost'] as double).toStringAsFixed(4)}');
    Logger.info('   Messages: ${stats['messageCount']}');
    if (stats['modelName'] != null) {
      Logger.info('   Model: ${stats['modelName']}');
    }
    if (stats['contextUsagePercent'] != null) {
      Logger.info(
          '   Context Usage: ${(stats['contextUsagePercent'] as double).toStringAsFixed(1)}%');
    }
  }
}
