// AI Usage Tracking Service
//
// Provides centralized tracking and budget enforcement for all AI API usage.
// Persists usage records to Firestore and enforces per-user spending limits.
//
// Part of the brutal audit Phase 13: AI Cost Tracking Infrastructure

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../models/ai_usage.dart';

/// Token estimation utility for approximate cost tracking
class TokenEstimator {
  TokenEstimator._();

  /// Estimate tokens from text using a simple heuristic
  /// Average of 4 characters per token for English text
  static int estimateTokens(String text) {
    if (text.isEmpty) return 0;
    // ~4 chars per token for English, ~2-3 for other languages
    return (text.length / 4).ceil();
  }

  /// Estimate tokens from a list of messages
  static int estimateFromMessages(List<dynamic> messages) {
    int total = 0;
    for (final msg in messages) {
      if (msg is Map) {
        final content = msg['content']?.toString() ?? '';
        total += estimateTokens(content);
      } else if (msg is String) {
        total += estimateTokens(msg);
      }
    }
    return total;
  }
}

/// AI model pricing constants (per token in USD)
/// Based on 2025 pricing from official sources
/// Updated: December 2025
class AIModelPricing {
  AIModelPricing._();

  // Gemini 2.5 Flash pricing (per 1M tokens) - May 2025
  static const gemini25FlashInput = 0.075 / 1000000;
  static const gemini25FlashOutput = 0.30 / 1000000;
  // Gemini 2.5 Pro pricing (per 1M tokens)
  static const gemini25ProInput = 1.25 / 1000000;
  static const gemini25ProOutput = 5.00 / 1000000;

  // Claude Sonnet 4.5 pricing (per 1M tokens) - May 2025
  static const claudeSonnet4Input = 3.00 / 1000000; // $3 per 1M input
  static const claudeSonnet4Output = 15.00 / 1000000; // $15 per 1M output
  // Claude Haiku (for lighter tasks)
  static const claudeHaikuInput = 0.25 / 1000000;
  static const claudeHaikuOutput = 1.25 / 1000000;

  // OpenAI pricing (per 1M tokens)
  static const gpt4oMiniInput = 0.15 / 1000000;
  static const gpt4oMiniOutput = 0.60 / 1000000;
  static const gpt4oInput = 2.50 / 1000000;
  static const gpt4oOutput = 10.00 / 1000000;

  // Whisper pricing (per second)
  static const whisperPerSecond = 0.006 / 60; // $0.006 per minute

  // Image generation pricing (per image)
  static const imagen3Standard = 0.02; // ~$0.02 per image (Imagen 3)
  static const dalleStandard = 0.040; // DALL-E 3 standard
  static const dalleHD = 0.080; // DALL-E 3 HD

  // Video generation pricing (per video)
  static const veo3Standard = 0.05; // ~$0.05 per video (Veo 3)

  /// Get input/output rates for a model
  static (double inputRate, double outputRate) getRates(
      String provider, String model) {
    final modelLower = model.toLowerCase();
    final providerLower = provider.toLowerCase();

    if (providerLower == 'gemini') {
      if (modelLower.contains('2.5') || modelLower.contains('flash')) {
        return (gemini25FlashInput, gemini25FlashOutput);
      }
      return (gemini25ProInput, gemini25ProOutput);
    }

    if (providerLower == 'claude') {
      if (modelLower.contains('haiku')) {
        return (claudeHaikuInput, claudeHaikuOutput);
      }
      // Sonnet 4.5 and above
      return (claudeSonnet4Input, claudeSonnet4Output);
    }

    if (providerLower == 'openai') {
      if (modelLower.contains('mini')) {
        return (gpt4oMiniInput, gpt4oMiniOutput);
      }
      return (gpt4oInput, gpt4oOutput);
    }

    // Default to cheap model rates
    return (gpt4oMiniInput, gpt4oMiniOutput);
  }

  /// Calculate cost for a request
  static double calculateCost({
    required String provider,
    required String model,
    required int promptTokens,
    required int completionTokens,
  }) {
    final rates = getRates(provider, model);
    return (promptTokens * rates.$1) + (completionTokens * rates.$2);
  }
}

/// Service for tracking AI usage and enforcing budgets
class AIUsageTrackingService extends ChangeNotifier {
  AIUsageTrackingService._();
  static final instance = AIUsageTrackingService._();

  // Dependencies
  FirebaseFirestore? _firestore;

  // State
  bool _initialized = false;
  final Map<String, AIUsageBudget> _cachedBudgets = {};

  // Configuration
  static const String _usageCollection = 'ai_usage';
  static const String _budgetsCollection = 'ai_budgets';

  /// Initialize the service with Firestore instance
  void initialize({FirebaseFirestore? firestore}) {
    _firestore = firestore ?? FirebaseFirestore.instance;
    _initialized = true;
  }

  /// Check if service is ready
  bool get isInitialized => _initialized;

  // ============================================================
  // USAGE TRACKING
  // ============================================================

  /// Record an AI usage event
  ///
  /// Call this after every AI API request to track tokens and cost.
  /// Returns the created record.
  Future<AIUsageRecord> trackUsage({
    required String userId,
    required String provider,
    required String model,
    required String taskType,
    required int promptTokens,
    required int completionTokens,
    String? sessionId,
    Map<String, dynamic>? metadata,
  }) async {
    _ensureInitialized();

    final totalTokens = promptTokens + completionTokens;

    // Calculate cost based on provider and model
    final cost = AIModelPricing.calculateCost(
      provider: provider,
      model: model,
      promptTokens: promptTokens,
      completionTokens: completionTokens,
    );

    // Create the record
    final record = AIUsageRecord(
      id: _generateRecordId(),
      userId: userId,
      provider: provider,
      model: model,
      taskType: taskType,
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      totalTokens: totalTokens,
      estimatedCost: cost,
      timestamp: DateTime.now(),
      sessionId: sessionId,
      metadata: metadata,
    );

    // Persist to Firestore
    await _persistRecord(record);

    // Update user's budget usage
    await _updateBudgetUsage(userId, cost, totalTokens);

    // Notify listeners (for real-time UI updates)
    notifyListeners();

    return record;
  }

  /// Quick tracking helper for chat requests
  Future<AIUsageRecord> trackChatUsage({
    required String userId,
    required String provider,
    required String model,
    required int promptTokens,
    required int completionTokens,
    String? sessionId,
  }) =>
      trackUsage(
        userId: userId,
        provider: provider,
        model: model,
        taskType: 'chat',
        promptTokens: promptTokens,
        completionTokens: completionTokens,
        sessionId: sessionId,
      );

  // ============================================================
  // BUDGET ENFORCEMENT
  // ============================================================

  /// Check if user can make a request based on their budget
  ///
  /// Returns a BudgetCheckResult indicating if the request is allowed.
  Future<BudgetCheckResult> checkBudget(String userId) async {
    _ensureInitialized();

    final budget = await getBudget(userId);
    if (budget == null) {
      // No budget = create default and allow
      await _createDefaultBudget(userId);
      return BudgetCheckResult.allowed();
    }

    // Check if budget resets are needed
    final updatedBudget = await _maybeResetBudget(budget);

    if (updatedBudget.isBudgetExceeded) {
      if (updatedBudget.isDailyBudgetExceeded) {
        final nextReset = _getNextDayReset();
        return BudgetCheckResult.denied(
          reason: 'Daily budget exceeded. Resets at midnight.',
          retryAfter: nextReset.difference(DateTime.now()),
        );
      }
      if (updatedBudget.isMonthlyBudgetExceeded) {
        final nextReset = _getNextMonthReset();
        return BudgetCheckResult.denied(
          reason: 'Monthly budget exceeded. Resets on the 1st.',
          retryAfter: nextReset.difference(DateTime.now()),
        );
      }
      return BudgetCheckResult.denied(
        reason: 'Budget exceeded. Please contact support.',
      );
    }

    return BudgetCheckResult.allowed(
      remainingBudget: updatedBudget.remainingDailyBudget,
      remainingTokens:
          updatedBudget.dailyTokenLimit - updatedBudget.currentDailyTokens,
    );
  }

  /// Convenience method to check if user can make request
  Future<bool> canMakeRequest({required String userId}) async {
    final result = await checkBudget(userId);
    return result.allowed;
  }

  /// Get user's current budget
  Future<AIUsageBudget?> getBudget(String userId) async {
    _ensureInitialized();

    // Check cache first
    if (_cachedBudgets.containsKey(userId)) {
      return _cachedBudgets[userId];
    }

    // Fetch from Firestore
    try {
      final doc =
          await _firestore!.collection(_budgetsCollection).doc(userId).get();

      if (!doc.exists) {
        return null;
      }

      final budget = AIUsageBudget.fromFirestore(doc);
      _cachedBudgets[userId] = budget;
      return budget;
    } catch (e) {
      debugPrint('Error fetching budget: $e');
      return null;
    }
  }

  /// Update user's budget limits (admin function)
  Future<void> updateBudgetLimits({
    required String userId,
    double? dailyBudgetUsd,
    double? monthlyBudgetUsd,
    int? dailyTokenLimit,
    int? monthlyTokenLimit,
  }) async {
    _ensureInitialized();

    var budget = await getBudget(userId);
    budget ??= AIUsageBudget(userId: userId);

    final updated = budget.copyWith(
      dailyBudgetUsd: dailyBudgetUsd,
      monthlyBudgetUsd: monthlyBudgetUsd,
      dailyTokenLimit: dailyTokenLimit,
      monthlyTokenLimit: monthlyTokenLimit,
    );

    await _saveBudget(updated);
  }

  /// Block or unblock a user's AI access
  Future<void> setUserBlocked(String userId, bool blocked) async {
    _ensureInitialized();

    var budget = await getBudget(userId);
    budget ??= AIUsageBudget(userId: userId);

    final updated = budget.copyWith(isBlocked: blocked);
    await _saveBudget(updated);
  }

  // ============================================================
  // USAGE QUERIES
  // ============================================================

  /// Get usage records for a user
  Future<List<AIUsageRecord>> getUsageRecords({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) async {
    _ensureInitialized();

    Query<Map<String, dynamic>> query = _firestore!
        .collection(_usageCollection)
        .doc(userId)
        .collection('records')
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (startDate != null) {
      query = query.where('timestamp',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
    }

    if (endDate != null) {
      query = query.where('timestamp',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate));
    }

    final snapshot = await query.get();

    return snapshot.docs
        .map((doc) => AIUsageRecord.fromFirestore(doc))
        .toList();
  }

  /// Get today's total spend for a user
  Future<double> getTodaySpend(String userId) async {
    final budget = await getBudget(userId);
    return budget?.currentDailySpend ?? 0;
  }

  /// Get this month's total spend for a user
  Future<double> getMonthSpend(String userId) async {
    final budget = await getBudget(userId);
    return budget?.currentMonthlySpend ?? 0;
  }

  /// Get usage summary for display
  Future<Map<String, dynamic>> getUsageSummary(String userId) async {
    final budget = await getBudget(userId);
    if (budget == null) {
      return {
        'dailySpend': 0.0,
        'monthlySpend': 0.0,
        'dailyLimit': 1.0,
        'monthlyLimit': 10.0,
        'dailyPercentage': 0.0,
        'monthlyPercentage': 0.0,
      };
    }

    return {
      'dailySpend': budget.currentDailySpend,
      'monthlySpend': budget.currentMonthlySpend,
      'dailyLimit': budget.dailyBudgetUsd,
      'monthlyLimit': budget.monthlyBudgetUsd,
      'dailyPercentage': budget.dailyUsagePercentage,
      'monthlyPercentage': budget.monthlyUsagePercentage,
      'dailyTokens': budget.currentDailyTokens,
      'monthlyTokens': budget.currentMonthlyTokens,
      'isBlocked': budget.isBlocked,
      'isExceeded': budget.isBudgetExceeded,
    };
  }

  // ============================================================
  // PRIVATE METHODS
  // ============================================================

  void _ensureInitialized() {
    if (!_initialized || _firestore == null) {
      throw StateError(
        'AIUsageTrackingService not initialized. Call initialize() first.',
      );
    }
  }

  String _generateRecordId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';
  }

  Future<void> _persistRecord(AIUsageRecord record) async {
    await _firestore!
        .collection(_usageCollection)
        .doc(record.userId)
        .collection('records')
        .doc(record.id)
        .set(record.toFirestore());
  }

  Future<void> _updateBudgetUsage(
      String userId, double cost, int tokens) async {
    var budget = await getBudget(userId);
    budget ??= await _createDefaultBudget(userId);

    // Maybe reset counters first
    budget = await _maybeResetBudget(budget);

    // Update counters
    final updated = budget.copyWith(
      currentDailySpend: budget.currentDailySpend + cost,
      currentMonthlySpend: budget.currentMonthlySpend + cost,
      currentDailyTokens: budget.currentDailyTokens + tokens,
      currentMonthlyTokens: budget.currentMonthlyTokens + tokens,
    );

    await _saveBudget(updated);
  }

  Future<AIUsageBudget> _createDefaultBudget(String userId) async {
    final budget = AIUsageBudget(userId: userId);
    await _saveBudget(budget);
    return budget;
  }

  Future<void> _saveBudget(AIUsageBudget budget) async {
    await _firestore!
        .collection(_budgetsCollection)
        .doc(budget.userId)
        .set(budget.toFirestore());

    _cachedBudgets[budget.userId] = budget;
  }

  Future<AIUsageBudget> _maybeResetBudget(AIUsageBudget budget) async {
    final now = DateTime.now();
    bool needsSave = false;
    var updated = budget;

    // Check daily reset
    if (!_isSameDay(budget.lastResetDaily, now)) {
      updated = updated.copyWith(
        currentDailySpend: 0.0,
        currentDailyTokens: 0,
        lastResetDaily: now,
      );
      needsSave = true;
    }

    // Check monthly reset
    if (!_isSameMonth(budget.lastResetMonthly, now)) {
      updated = updated.copyWith(
        currentMonthlySpend: 0.0,
        currentMonthlyTokens: 0,
        lastResetMonthly: now,
      );
      needsSave = true;
    }

    if (needsSave) {
      await _saveBudget(updated);
    }

    return updated;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isSameMonth(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month;
  }

  DateTime _getNextDayReset() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1);
  }

  DateTime _getNextMonthReset() {
    final now = DateTime.now();
    return DateTime(now.year, now.month + 1, 1);
  }

  /// Clear cached data (useful for testing or force refresh)
  void clearCache() {
    _cachedBudgets.clear();
    notifyListeners();
  }
}
