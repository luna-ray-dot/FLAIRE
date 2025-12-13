// lib/models/ai_usage.dart
//
// AI Usage tracking model for cost management and budget enforcement.
// Tracks token usage, costs, and rate limits per user/session.

import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single AI API call for usage tracking
class AIUsageRecord {
  final String id;
  final String userId;
  final String provider; // 'openai', 'gemini', 'claude', 'whisper', 'dalle'
  final String model; // 'gpt-4o-mini', 'gemini-pro', 'claude-3-haiku', etc.
  final String
      taskType; // 'chat', 'summarization', 'image_gen', 'transcription'
  final int promptTokens;
  final int completionTokens;
  final int totalTokens;
  final double estimatedCost; // USD
  final DateTime timestamp;
  final String? sessionId;
  final Map<String, dynamic>? metadata;

  AIUsageRecord({
    required this.id,
    required this.userId,
    required this.provider,
    required this.model,
    required this.taskType,
    required this.promptTokens,
    required this.completionTokens,
    required this.totalTokens,
    required this.estimatedCost,
    required this.timestamp,
    this.sessionId,
    this.metadata,
  });

  factory AIUsageRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AIUsageRecord(
      id: doc.id,
      userId: data['userId'] ?? '',
      provider: data['provider'] ?? '',
      model: data['model'] ?? '',
      taskType: data['taskType'] ?? 'chat',
      promptTokens: data['promptTokens'] ?? 0,
      completionTokens: data['completionTokens'] ?? 0,
      totalTokens: data['totalTokens'] ?? 0,
      estimatedCost: (data['estimatedCost'] ?? 0.0).toDouble(),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      sessionId: data['sessionId'],
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'provider': provider,
      'model': model,
      'taskType': taskType,
      'promptTokens': promptTokens,
      'completionTokens': completionTokens,
      'totalTokens': totalTokens,
      'estimatedCost': estimatedCost,
      'timestamp': Timestamp.fromDate(timestamp),
      'sessionId': sessionId,
      'metadata': metadata,
    };
  }
}

/// User's AI usage budget and current usage
class AIUsageBudget {
  final String userId;
  final double dailyBudgetUsd;
  final double monthlyBudgetUsd;
  final int dailyTokenLimit;
  final int monthlyTokenLimit;
  final double currentDailySpend;
  final double currentMonthlySpend;
  final int currentDailyTokens;
  final int currentMonthlyTokens;
  final DateTime lastResetDaily;
  final DateTime lastResetMonthly;
  final bool isBlocked; // True if user exceeded budget

  AIUsageBudget({
    required this.userId,
    this.dailyBudgetUsd = 1.0, // $1/day default
    this.monthlyBudgetUsd = 10.0, // $10/month default
    this.dailyTokenLimit = 100000, // 100K tokens/day default
    this.monthlyTokenLimit = 1000000, // 1M tokens/month default
    this.currentDailySpend = 0.0,
    this.currentMonthlySpend = 0.0,
    this.currentDailyTokens = 0,
    this.currentMonthlyTokens = 0,
    DateTime? lastResetDaily,
    DateTime? lastResetMonthly,
    this.isBlocked = false,
  })  : lastResetDaily = lastResetDaily ?? DateTime.now(),
        lastResetMonthly = lastResetMonthly ?? DateTime.now();

  factory AIUsageBudget.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AIUsageBudget(
      userId: doc.id,
      dailyBudgetUsd: (data['dailyBudgetUsd'] ?? 1.0).toDouble(),
      monthlyBudgetUsd: (data['monthlyBudgetUsd'] ?? 10.0).toDouble(),
      dailyTokenLimit: data['dailyTokenLimit'] ?? 100000,
      monthlyTokenLimit: data['monthlyTokenLimit'] ?? 1000000,
      currentDailySpend: (data['currentDailySpend'] ?? 0.0).toDouble(),
      currentMonthlySpend: (data['currentMonthlySpend'] ?? 0.0).toDouble(),
      currentDailyTokens: data['currentDailyTokens'] ?? 0,
      currentMonthlyTokens: data['currentMonthlyTokens'] ?? 0,
      lastResetDaily:
          (data['lastResetDaily'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastResetMonthly:
          (data['lastResetMonthly'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isBlocked: data['isBlocked'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'dailyBudgetUsd': dailyBudgetUsd,
      'monthlyBudgetUsd': monthlyBudgetUsd,
      'dailyTokenLimit': dailyTokenLimit,
      'monthlyTokenLimit': monthlyTokenLimit,
      'currentDailySpend': currentDailySpend,
      'currentMonthlySpend': currentMonthlySpend,
      'currentDailyTokens': currentDailyTokens,
      'currentMonthlyTokens': currentMonthlyTokens,
      'lastResetDaily': Timestamp.fromDate(lastResetDaily),
      'lastResetMonthly': Timestamp.fromDate(lastResetMonthly),
      'isBlocked': isBlocked,
    };
  }

  /// Check if daily budget is exceeded
  bool get isDailyBudgetExceeded =>
      currentDailySpend >= dailyBudgetUsd ||
      currentDailyTokens >= dailyTokenLimit;

  /// Check if monthly budget is exceeded
  bool get isMonthlyBudgetExceeded =>
      currentMonthlySpend >= monthlyBudgetUsd ||
      currentMonthlyTokens >= monthlyTokenLimit;

  /// Check if any budget is exceeded
  bool get isBudgetExceeded =>
      isDailyBudgetExceeded || isMonthlyBudgetExceeded || isBlocked;

  /// Remaining daily budget in USD
  double get remainingDailyBudget =>
      (dailyBudgetUsd - currentDailySpend).clamp(0, dailyBudgetUsd);

  /// Remaining monthly budget in USD
  double get remainingMonthlyBudget =>
      (monthlyBudgetUsd - currentMonthlySpend).clamp(0, monthlyBudgetUsd);

  /// Usage percentage (0.0 to 1.0) for daily budget
  double get dailyUsagePercentage =>
      (currentDailySpend / dailyBudgetUsd).clamp(0.0, 1.0);

  /// Usage percentage (0.0 to 1.0) for monthly budget
  double get monthlyUsagePercentage =>
      (currentMonthlySpend / monthlyBudgetUsd).clamp(0.0, 1.0);

  /// Copy with updated values
  AIUsageBudget copyWith({
    double? dailyBudgetUsd,
    double? monthlyBudgetUsd,
    int? dailyTokenLimit,
    int? monthlyTokenLimit,
    double? currentDailySpend,
    double? currentMonthlySpend,
    int? currentDailyTokens,
    int? currentMonthlyTokens,
    DateTime? lastResetDaily,
    DateTime? lastResetMonthly,
    bool? isBlocked,
  }) {
    return AIUsageBudget(
      userId: userId,
      dailyBudgetUsd: dailyBudgetUsd ?? this.dailyBudgetUsd,
      monthlyBudgetUsd: monthlyBudgetUsd ?? this.monthlyBudgetUsd,
      dailyTokenLimit: dailyTokenLimit ?? this.dailyTokenLimit,
      monthlyTokenLimit: monthlyTokenLimit ?? this.monthlyTokenLimit,
      currentDailySpend: currentDailySpend ?? this.currentDailySpend,
      currentMonthlySpend: currentMonthlySpend ?? this.currentMonthlySpend,
      currentDailyTokens: currentDailyTokens ?? this.currentDailyTokens,
      currentMonthlyTokens: currentMonthlyTokens ?? this.currentMonthlyTokens,
      lastResetDaily: lastResetDaily ?? this.lastResetDaily,
      lastResetMonthly: lastResetMonthly ?? this.lastResetMonthly,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }
}

/// Result of a budget check
class BudgetCheckResult {
  final bool allowed;
  final String? reason;
  final double? remainingBudget;
  final int? remainingTokens;
  final Duration? retryAfter;

  const BudgetCheckResult({
    required this.allowed,
    this.reason,
    this.remainingBudget,
    this.remainingTokens,
    this.retryAfter,
  });

  factory BudgetCheckResult.allowed({
    double? remainingBudget,
    int? remainingTokens,
  }) {
    return BudgetCheckResult(
      allowed: true,
      remainingBudget: remainingBudget,
      remainingTokens: remainingTokens,
    );
  }

  factory BudgetCheckResult.denied({
    required String reason,
    Duration? retryAfter,
  }) {
    return BudgetCheckResult(
      allowed: false,
      reason: reason,
      retryAfter: retryAfter,
    );
  }
}
