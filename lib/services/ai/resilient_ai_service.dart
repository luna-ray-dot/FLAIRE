/// Resilient AI Service with Fallback Chain
///
/// Provides enterprise-grade AI service with automatic failover:
/// - Primary: Claude Sonnet 4.5 (best for education)
/// - Secondary: ChatGPT (reliable fallback)
/// - Tertiary: Gemini (Google's model)
/// - Emergency: Cached responses + offline mode
///
/// Features:
/// - Automatic failover on service unavailability
/// - Response caching for offline access
/// - Circuit breaker pattern to prevent cascade failures
/// - Health monitoring and metrics
/// - Graceful degradation
library;

import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/result/result.dart';
import '../../utils/logger.dart';
import 'claude_service.dart';
import '../chatgpt_service_v2.dart';
import '../gemini_service.dart';

/// AI Provider status
enum AIProviderStatus {
  healthy,
  degraded,
  unhealthy,
  unknown,
}

/// AI Provider identifier
enum AIProvider {
  claude,
  chatgpt,
  gemini,
  cached,
}

/// Result with provider info
class AIResult<T> {
  final T? data;
  final String? error;
  final AIProvider provider;
  final bool fromCache;
  final Duration responseTime;
  final int? retryCount;

  const AIResult({
    this.data,
    this.error,
    required this.provider,
    this.fromCache = false,
    this.responseTime = Duration.zero,
    this.retryCount,
  });

  bool get isSuccess => data != null && error == null;
  bool get isError => error != null;

  Result<T> toResult() {
    if (isSuccess) {
      return Result.success(data as T);
    }
    return Result.error(error ?? 'Unknown error');
  }
}

/// Circuit breaker state
class CircuitBreaker {
  final String serviceName;
  final int failureThreshold;
  final Duration resetTimeout;

  int _failureCount = 0;
  DateTime? _lastFailure;
  bool _isOpen = false;

  CircuitBreaker({
    required this.serviceName,
    this.failureThreshold = 3,
    this.resetTimeout = const Duration(minutes: 5),
  });

  bool get isOpen {
    if (!_isOpen) return false;

    // Check if we should reset (half-open state)
    if (_lastFailure != null &&
        DateTime.now().difference(_lastFailure!) > resetTimeout) {
      Logger.info(
          '🔌 Circuit breaker for $serviceName entering half-open state');
      return false; // Allow one request through
    }

    return true;
  }

  void recordSuccess() {
    _failureCount = 0;
    _isOpen = false;
    Logger.debug('✅ Circuit breaker for $serviceName: Success recorded');
  }

  void recordFailure() {
    _failureCount++;
    _lastFailure = DateTime.now();

    if (_failureCount >= failureThreshold) {
      _isOpen = true;
      Logger.warning(
        '🔴 Circuit breaker for $serviceName OPEN after $_failureCount failures',
      );
    }
  }

  void reset() {
    _failureCount = 0;
    _isOpen = false;
    _lastFailure = null;
  }
}

/// Health status for a provider
class ProviderHealth {
  final AIProvider provider;
  final AIProviderStatus status;
  final DateTime lastChecked;
  final int successRate; // Percentage
  final Duration avgResponseTime;
  final String? lastError;

  const ProviderHealth({
    required this.provider,
    required this.status,
    required this.lastChecked,
    required this.successRate,
    required this.avgResponseTime,
    this.lastError,
  });

  Map<String, dynamic> toMap() => {
        'provider': provider.name,
        'status': status.name,
        'lastChecked': lastChecked.toIso8601String(),
        'successRate': successRate,
        'avgResponseTime': avgResponseTime.inMilliseconds,
        'lastError': lastError,
      };
}

/// Resilient AI Service - Main Entry Point
class ResilientAIService {
  static ResilientAIService? _instance;

  static ResilientAIService get instance {
    _instance ??= ResilientAIService._();
    return _instance!;
  }

  ResilientAIService._();

  // Services
  ClaudeService? _claudeService;
  ChatGPTServiceV2? _chatgptService;
  GeminiService? _geminiService;

  // Circuit breakers
  final Map<AIProvider, CircuitBreaker> _circuitBreakers = {
    AIProvider.claude: CircuitBreaker(serviceName: 'Claude'),
    AIProvider.chatgpt: CircuitBreaker(serviceName: 'ChatGPT'),
    AIProvider.gemini: CircuitBreaker(serviceName: 'Gemini'),
  };

  // Health tracking
  final Map<AIProvider, List<bool>> _recentResults = {
    AIProvider.claude: [],
    AIProvider.chatgpt: [],
    AIProvider.gemini: [],
  };
  final Map<AIProvider, List<Duration>> _responseTimes = {
    AIProvider.claude: [],
    AIProvider.chatgpt: [],
    AIProvider.gemini: [],
  };
  final Map<AIProvider, String?> _lastErrors = {};

  // Cache
  static const String _cachePrefix = 'ai_response_cache_';
  static const int _maxCacheEntries = 100;
  static const Duration _cacheTTL = Duration(days: 7);

  // Configuration
  bool _initialized = false;
  List<AIProvider> _fallbackOrder = [
    AIProvider.claude,
    AIProvider.chatgpt,
    AIProvider.gemini,
    AIProvider.cached,
  ];

  /// Initialize the service with API clients
  Future<void> initialize({
    ClaudeService? claudeService,
    ChatGPTServiceV2? chatgptService,
    GeminiService? geminiService,
    List<AIProvider>? customFallbackOrder,
  }) async {
    _claudeService = claudeService ?? ClaudeService();
    _chatgptService = chatgptService;
    _geminiService = geminiService ?? GeminiService();

    if (customFallbackOrder != null) {
      _fallbackOrder = customFallbackOrder;
    }

    _initialized = true;
    Logger.info('🤖 ResilientAIService initialized with fallback chain: '
        '${_fallbackOrder.map((p) => p.name).join(' → ')}');
  }

  /// Chat with AI using fallback chain
  ///
  /// Tries each provider in order until one succeeds.
  /// Caches successful responses for offline use.
  Future<AIResult<String>> chat(
    String message, {
    String? context,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = 4096,
    bool useCache = true,
    String? cacheKey,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    final effectiveCacheKey = cacheKey ?? _generateCacheKey(message, context);

    // Check cache first if enabled
    if (useCache) {
      final cached = await _getFromCache(effectiveCacheKey);
      if (cached != null) {
        Logger.info('📦 Using cached AI response');
        return AIResult(
          data: cached,
          provider: AIProvider.cached,
          fromCache: true,
        );
      }
    }

    // Try each provider in fallback order
    int retryCount = 0;
    for (final provider in _fallbackOrder) {
      if (provider == AIProvider.cached) continue; // Skip cache in fallback

      final circuitBreaker = _circuitBreakers[provider];
      if (circuitBreaker?.isOpen ?? false) {
        Logger.debug('⏭️ Skipping $provider - circuit breaker open');
        continue;
      }

      final stopwatch = Stopwatch()..start();

      try {
        final result = await _chatWithProvider(
          provider: provider,
          message: message,
          context: context,
          systemPrompt: systemPrompt,
          temperature: temperature,
          maxTokens: maxTokens,
        );

        stopwatch.stop();

        if (result != null) {
          // Record success
          _recordSuccess(provider, stopwatch.elapsed);

          // Cache the response
          if (useCache) {
            await _saveToCache(effectiveCacheKey, result);
          }

          return AIResult(
            data: result,
            provider: provider,
            responseTime: stopwatch.elapsed,
            retryCount: retryCount,
          );
        }
      } catch (e, stackTrace) {
        stopwatch.stop();
        Logger.error('❌ $provider failed: $e\n$stackTrace');
        _recordFailure(provider, e.toString());
        retryCount++;
      }
    }

    // All providers failed - try cache as last resort
    final cachedFallback = await _getFromCache(effectiveCacheKey);
    if (cachedFallback != null) {
      Logger.warning('⚠️ All AI providers failed, using stale cache');
      return AIResult(
        data: cachedFallback,
        provider: AIProvider.cached,
        fromCache: true,
        retryCount: retryCount,
      );
    }

    // Complete failure
    return AIResult(
      error: 'All AI providers unavailable. Please check your connection.',
      provider: AIProvider.claude,
      retryCount: retryCount,
    );
  }

  /// Generate structured content (JSON) with fallback
  Future<AIResult<Map<String, dynamic>>> generateStructured(
    String prompt, {
    String? systemPrompt,
    double temperature = 0.3,
    int maxTokens = 4096,
    bool useCache = true,
    String? cacheKey,
  }) async {
    final result = await chat(
      prompt,
      systemPrompt: systemPrompt ??
          'You are an expert AI assistant. Always respond with valid JSON only, no additional text or markdown.',
      temperature: temperature,
      maxTokens: maxTokens,
      useCache: useCache,
      cacheKey: cacheKey,
    );

    if (result.isError) {
      return AIResult(
        error: result.error,
        provider: result.provider,
        fromCache: result.fromCache,
        retryCount: result.retryCount,
      );
    }

    try {
      // Parse JSON from response
      final jsonStr = _extractJson(result.data!);
      final parsed = json.decode(jsonStr) as Map<String, dynamic>;

      return AIResult(
        data: parsed,
        provider: result.provider,
        fromCache: result.fromCache,
        responseTime: result.responseTime,
        retryCount: result.retryCount,
      );
    } catch (e) {
      Logger.error('Failed to parse AI response as JSON: $e');
      return AIResult(
        error: 'Invalid JSON response from AI: $e',
        provider: result.provider,
        retryCount: result.retryCount,
      );
    }
  }

  /// Chat with specific provider
  Future<String?> _chatWithProvider({
    required AIProvider provider,
    required String message,
    String? context,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = 4096,
  }) async {
    switch (provider) {
      case AIProvider.claude:
        if (_claudeService == null) return null;
        return await _claudeService!.chat(
          message,
          context: context,
          systemPrompt: systemPrompt,
          temperature: temperature,
          maxTokens: maxTokens,
        );

      case AIProvider.chatgpt:
        if (_chatgptService == null) return null;
        final messages = <Map<String, String>>[];
        if (systemPrompt != null) {
          messages.add({'role': 'system', 'content': systemPrompt});
        }
        if (context != null) {
          messages.add({'role': 'user', 'content': context});
          messages.add({
            'role': 'assistant',
            'content': 'I understand the context. How can I help?'
          });
        }
        messages.add({'role': 'user', 'content': message});

        final result = await _chatgptService!.chatWithMessages(
          messages: messages,
          temperature: temperature,
          maxTokens: maxTokens,
        );
        return result.isSuccess ? result.data : null;

      case AIProvider.gemini:
        if (_geminiService == null) return null;
        // Use Gemini's chat capability
        final fullPrompt = [
          if (systemPrompt != null) 'System: $systemPrompt\n',
          if (context != null) 'Context: $context\n',
          'User: $message',
        ].join('\n');

        final result = await _geminiService!.chat(message: fullPrompt);
        return result.isSuccess ? result.data : null;

      case AIProvider.cached:
        return null; // Cache is handled separately
    }
  }

  /// Record successful request
  void _recordSuccess(AIProvider provider, Duration responseTime) {
    _recentResults[provider]?.add(true);
    _responseTimes[provider]?.add(responseTime);
    _lastErrors[provider] = null;

    // Keep only last 20 results
    if ((_recentResults[provider]?.length ?? 0) > 20) {
      _recentResults[provider]?.removeAt(0);
    }
    if ((_responseTimes[provider]?.length ?? 0) > 20) {
      _responseTimes[provider]?.removeAt(0);
    }

    _circuitBreakers[provider]?.recordSuccess();
  }

  /// Record failed request
  void _recordFailure(AIProvider provider, String error) {
    _recentResults[provider]?.add(false);
    _lastErrors[provider] = error;

    if ((_recentResults[provider]?.length ?? 0) > 20) {
      _recentResults[provider]?.removeAt(0);
    }

    _circuitBreakers[provider]?.recordFailure();
  }

  /// Get health status for all providers
  Map<AIProvider, ProviderHealth> getHealthStatus() {
    final status = <AIProvider, ProviderHealth>{};

    for (final provider in [
      AIProvider.claude,
      AIProvider.chatgpt,
      AIProvider.gemini
    ]) {
      final results = _recentResults[provider] ?? [];
      final times = _responseTimes[provider] ?? [];
      final lastError = _lastErrors[provider];

      int successCount = results.where((r) => r).length;
      int successRate =
          results.isEmpty ? 100 : (successCount / results.length * 100).round();

      Duration avgTime = Duration.zero;
      if (times.isNotEmpty) {
        final totalMs = times.fold<int>(0, (sum, d) => sum + d.inMilliseconds);
        avgTime = Duration(milliseconds: totalMs ~/ times.length);
      }

      AIProviderStatus providerStatus;
      if (results.isEmpty) {
        providerStatus = AIProviderStatus.unknown;
      } else if (successRate >= 90) {
        providerStatus = AIProviderStatus.healthy;
      } else if (successRate >= 50) {
        providerStatus = AIProviderStatus.degraded;
      } else {
        providerStatus = AIProviderStatus.unhealthy;
      }

      status[provider] = ProviderHealth(
        provider: provider,
        status: providerStatus,
        lastChecked: DateTime.now(),
        successRate: successRate,
        avgResponseTime: avgTime,
        lastError: lastError,
      );
    }

    return status;
  }

  /// Reset circuit breakers (for testing or manual recovery)
  void resetCircuitBreakers() {
    for (final cb in _circuitBreakers.values) {
      cb.reset();
    }
    Logger.info('🔄 All circuit breakers reset');
  }

  // =========================================================================
  // CACHING
  // =========================================================================

  String _generateCacheKey(String message, String? context) {
    final content = '$message${context ?? ''}';
    // Simple hash for cache key
    return content.hashCode.toRadixString(16);
  }

  Future<String?> _getFromCache(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheJson = prefs.getString('$_cachePrefix$key');

      if (cacheJson == null) return null;

      final cacheData = json.decode(cacheJson) as Map<String, dynamic>;
      final timestamp = DateTime.parse(cacheData['timestamp'] as String);

      // Check if cache is expired
      if (DateTime.now().difference(timestamp) > _cacheTTL) {
        await prefs.remove('$_cachePrefix$key');
        return null;
      }

      return cacheData['response'] as String?;
    } catch (e) {
      Logger.error('Cache read error: $e');
      return null;
    }
  }

  Future<void> _saveToCache(String key, String response) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final cacheData = {
        'response': response,
        'timestamp': DateTime.now().toIso8601String(),
      };

      await prefs.setString('$_cachePrefix$key', json.encode(cacheData));

      // Clean up old entries if needed
      await _cleanupCache(prefs);
    } catch (e) {
      Logger.error('Cache write error: $e');
    }
  }

  Future<void> _cleanupCache(SharedPreferences prefs) async {
    try {
      final keys =
          prefs.getKeys().where((k) => k.startsWith(_cachePrefix)).toList();

      if (keys.length <= _maxCacheEntries) return;

      // Sort by timestamp and remove oldest
      final entries = <MapEntry<String, DateTime>>[];
      for (final key in keys) {
        try {
          final cacheJson = prefs.getString(key);
          if (cacheJson != null) {
            final cacheData = json.decode(cacheJson) as Map<String, dynamic>;
            final timestamp = DateTime.parse(cacheData['timestamp'] as String);
            entries.add(MapEntry(key, timestamp));
          }
        } catch (_) {
          // Remove invalid entries
          await prefs.remove(key);
        }
      }

      entries.sort((a, b) => a.value.compareTo(b.value));

      // Remove oldest entries
      final toRemove = entries.take(entries.length - _maxCacheEntries + 10);
      for (final entry in toRemove) {
        await prefs.remove(entry.key);
      }
    } catch (e) {
      Logger.error('Cache cleanup error: $e');
    }
  }

  /// Clear all cached responses
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys =
          prefs.getKeys().where((k) => k.startsWith(_cachePrefix)).toList();
      for (final key in keys) {
        await prefs.remove(key);
      }
      Logger.info('🗑️ AI response cache cleared');
    } catch (e) {
      Logger.error('Cache clear error: $e');
    }
  }

  // =========================================================================
  // UTILITIES
  // =========================================================================

  /// Extract JSON from AI response (handles markdown code blocks)
  String _extractJson(String response) {
    // Try to find JSON in markdown code blocks
    final codeBlockMatch =
        RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(response);
    if (codeBlockMatch != null) {
      return codeBlockMatch.group(1)!.trim();
    }

    // Try to find raw JSON object or array
    final jsonMatch = RegExp(r'(\{[\s\S]*\}|\[[\s\S]*\])').firstMatch(response);
    if (jsonMatch != null) {
      return jsonMatch.group(1)!.trim();
    }

    // Return as-is and let JSON.decode handle it
    return response.trim();
  }
}

/// Extension to add chat method to GeminiService if not present
extension GeminiChatExtension on GeminiService {
  Future<Result<String>> chat(String prompt) async {
    try {
      // Use the underlying Gemini API for text generation
      // This is a simplified implementation
      final response = await generateText(prompt);
      return response;
    } catch (e) {
      return Result.error('Gemini chat failed: $e');
    }
  }

  Future<Result<String>> generateText(String prompt) async {
    // This would need to be implemented based on actual Gemini text API
    // For now, return error to skip to next provider
    return Result.error('Gemini text generation not available');
  }
}
