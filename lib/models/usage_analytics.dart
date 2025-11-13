/// Model representing aggregated usage analytics data
class UsageAnalytics {
  final String userId;
  final DateTime startDate;
  final DateTime endDate;
  final int totalTokens;
  final double totalCost;
  final int conversationCount;
  final int messageCount;
  final Map<String, int> tokensByModel;
  final Map<String, double> costByModel;
  final List<DailyUsage> dailyUsage;
  final List<ConversationStats> topConversations;

  const UsageAnalytics({
    required this.userId,
    required this.startDate,
    required this.endDate,
    required this.totalTokens,
    required this.totalCost,
    required this.conversationCount,
    required this.messageCount,
    required this.tokensByModel,
    required this.costByModel,
    required this.dailyUsage,
    required this.topConversations,
  });

  /// Average cost per conversation
  double get averageCostPerConversation {
    return conversationCount > 0 ? totalCost / conversationCount : 0.0;
  }

  /// Average tokens per conversation
  double get averageTokensPerConversation {
    return conversationCount > 0 ? totalTokens / conversationCount : 0.0;
  }

  /// Average cost per message
  double get averageCostPerMessage {
    return messageCount > 0 ? totalCost / messageCount : 0.0;
  }

  /// Average tokens per message
  double get averageTokensPerMessage {
    return messageCount > 0 ? totalTokens / messageCount : 0.0;
  }

  /// Most used model ID
  String? get mostUsedModel {
    if (tokensByModel.isEmpty) return null;
    return tokensByModel.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  /// Most expensive model ID
  String? get mostExpensiveModel {
    if (costByModel.isEmpty) return null;
    return costByModel.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'totalTokens': totalTokens,
        'totalCost': totalCost,
        'conversationCount': conversationCount,
        'messageCount': messageCount,
        'tokensByModel': tokensByModel,
        'costByModel': costByModel,
        'dailyUsage': dailyUsage.map((d) => d.toMap()).toList(),
        'topConversations': topConversations.map((c) => c.toMap()).toList(),
      };

  factory UsageAnalytics.fromMap(Map<String, dynamic> map) => UsageAnalytics(
        userId: map['userId'] as String,
        startDate: DateTime.parse(map['startDate'] as String),
        endDate: DateTime.parse(map['endDate'] as String),
        totalTokens: map['totalTokens'] as int,
        totalCost: (map['totalCost'] as num).toDouble(),
        conversationCount: map['conversationCount'] as int,
        messageCount: map['messageCount'] as int,
        tokensByModel: Map<String, int>.from(map['tokensByModel'] as Map),
        costByModel: Map<String, double>.from(
          (map['costByModel'] as Map).map(
            (k, v) => MapEntry(k as String, (v as num).toDouble()),
          ),
        ),
        dailyUsage: (map['dailyUsage'] as List)
            .map((d) => DailyUsage.fromMap(d as Map<String, dynamic>))
            .toList(),
        topConversations: (map['topConversations'] as List)
            .map((c) => ConversationStats.fromMap(c as Map<String, dynamic>))
            .toList(),
      );
}

/// Daily usage data point
class DailyUsage {
  final DateTime date;
  final int tokens;
  final double cost;
  final int messageCount;
  final Map<String, int> modelUsage;

  const DailyUsage({
    required this.date,
    required this.tokens,
    required this.cost,
    required this.messageCount,
    required this.modelUsage,
  });

  Map<String, dynamic> toMap() => {
        'date': date.toIso8601String(),
        'tokens': tokens,
        'cost': cost,
        'messageCount': messageCount,
        'modelUsage': modelUsage,
      };

  factory DailyUsage.fromMap(Map<String, dynamic> map) => DailyUsage(
        date: DateTime.parse(map['date'] as String),
        tokens: map['tokens'] as int,
        cost: (map['cost'] as num).toDouble(),
        messageCount: map['messageCount'] as int,
        modelUsage: Map<String, int>.from(map['modelUsage'] as Map),
      );
}

/// Conversation statistics
class ConversationStats {
  final String conversationId;
  final String title;
  final int totalTokens;
  final double totalCost;
  final String? modelId;
  final String? modelName;
  final int messageCount;
  final DateTime createdAt;
  final DateTime lastUpdated;

  const ConversationStats({
    required this.conversationId,
    required this.title,
    required this.totalTokens,
    required this.totalCost,
    this.modelId,
    this.modelName,
    required this.messageCount,
    required this.createdAt,
    required this.lastUpdated,
  });

  /// Average tokens per message
  double get averageTokensPerMessage {
    return messageCount > 0 ? totalTokens / messageCount : 0.0;
  }

  /// Average cost per message
  double get averageCostPerMessage {
    return messageCount > 0 ? totalCost / messageCount : 0.0;
  }

  Map<String, dynamic> toMap() => {
        'conversationId': conversationId,
        'title': title,
        'totalTokens': totalTokens,
        'totalCost': totalCost,
        'modelId': modelId,
        'modelName': modelName,
        'messageCount': messageCount,
        'createdAt': createdAt.toIso8601String(),
        'lastUpdated': lastUpdated.toIso8601String(),
      };

  factory ConversationStats.fromMap(Map<String, dynamic> map) =>
      ConversationStats(
        conversationId: map['conversationId'] as String,
        title: map['title'] as String,
        totalTokens: map['totalTokens'] as int,
        totalCost: (map['totalCost'] as num).toDouble(),
        modelId: map['modelId'] as String?,
        modelName: map['modelName'] as String?,
        messageCount: map['messageCount'] as int,
        createdAt: DateTime.parse(map['createdAt'] as String),
        lastUpdated: DateTime.parse(map['lastUpdated'] as String),
      );
}

/// Analytics period enum
enum AnalyticsPeriod {
  today('Today', 1),
  week('Last 7 Days', 7),
  month('Last 30 Days', 30),
  quarter('Last 90 Days', 90),
  year('Last Year', 365),
  all('All Time', -1);

  final String label;
  final int days;

  const AnalyticsPeriod(this.label, this.days);

  DateTime get startDate {
    if (days == -1) {
      // All time - return a very old date
      return DateTime(2020, 1, 1);
    }
    return DateTime.now().subtract(Duration(days: days));
  }

  DateTime get endDate => DateTime.now();
}
