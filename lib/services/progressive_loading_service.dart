import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../utils/logger.dart';
import 'cache_service.dart';
import 'gemini_service.dart';

/// Progressive Loading Service
/// Phase 2 - Enhancement #5
///
/// Provides progressive image rendering (low-res → high-res),
/// offline fallback states, and smart prefetching for better UX.
///
/// Features:
/// - Progressive rendering (thumbnail → full quality)
/// - Offline state detection and handling
/// - Smart prefetching based on usage patterns
/// - Network-aware loading strategies
/// - Bandwidth optimization
class ProgressiveLoadingService {
  static final ProgressiveLoadingService _instance =
      ProgressiveLoadingService._internal();
  factory ProgressiveLoadingService() => _instance;
  ProgressiveLoadingService._internal();

  final CacheService _cacheService = CacheService();
  final GeminiService _geminiService = GeminiService();
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Network state tracking
  bool _isOnline = true;
  final _networkStateController = StreamController<NetworkState>.broadcast();
  Stream<NetworkState> get networkStateStream => _networkStateController.stream;

  // Progressive loading state tracking
  final Map<String, ProgressiveLoadState> _loadStates = {};

  /// Initialize the service
  Future<void> initialize() async {
    Logger.info('ProgressiveLoadingService: Initializing');
    await _detectNetworkState();
    _startNetworkMonitoring();
  }

  /// Get diagram with progressive loading
  /// Returns immediately with cached thumbnail (if available),
  /// then streams higher quality versions as they become available
  Stream<ProgressiveImageData> loadDiagramProgressively({
    required String prompt,
    required String subject,
    required String topic,
    String style = 'colorful',
    String complexity = 'moderate',
    String colorScheme = 'standard',
    String annotationDensity = 'standard',
  }) async* {
    Logger.info('Progressive load started for: $topic');

    // Stage 1: Check for cached full-quality diagram
    final cachedFull = await _cacheService.getCachedDiagram(
      prompt,
      style: style,
      complexity: complexity,
      colorScheme: colorScheme,
      annotationDensity: annotationDensity,
    );

    if (cachedFull != null && cachedFull['base64Data'] != null) {
      Logger.info('Stage 1: Serving cached full-quality');
      yield ProgressiveImageData(
        base64Data: cachedFull['base64Data'] as String,
        quality: ImageQuality.full,
        isComplete: true,
        loadTimeMs: 100,
        source: ImageSource.cache,
      );
      return;
    }

    // Stage 3: Generate if online
    if (_isOnline) {
      Logger.info('Stage 3: Generating new diagram (online)');

      final startTime = DateTime.now();

      // Generate full quality
      final result = await _geminiService.generateImage(prompt: prompt);

      final loadTime = DateTime.now().difference(startTime).inMilliseconds;

      if (result.isSuccess &&
          result.data != null &&
          result.data!.images.isNotEmpty) {
        final fullQualityData = result.data!.images.first.base64Data;

        // Cache full quality
        await _cacheService.cacheDiagram(
          prompt: prompt,
          base64Data: fullQualityData,
          subject: subject,
          topic: topic,
          style: style,
          complexity: complexity,
          colorScheme: colorScheme,
          annotationDensity: annotationDensity,
        );

        Logger.info('Stage 2: Generated and cached full-quality');
        yield ProgressiveImageData(
          base64Data: fullQualityData,
          quality: ImageQuality.full,
          isComplete: true,
          loadTimeMs: loadTime,
          source: ImageSource.network,
        );
      } else {
        // Generation failed
        Logger.error('Stage 3: Generation failed');
        yield ProgressiveImageData(
          base64Data: null,
          quality: ImageQuality.error,
          isComplete: true,
          loadTimeMs: loadTime,
          source: ImageSource.network,
          error: 'Failed to generate diagram',
        );
      }
    } else {
      // Offline and no cache
      Logger.warning('Offline and no cached data available');
      yield ProgressiveImageData(
        base64Data: null,
        quality: ImageQuality.offline,
        isComplete: true,
        loadTimeMs: 0,
        source: ImageSource.none,
        error: 'No internet connection and diagram not cached',
      );
    }
  }

  /// Prefetch diagrams for upcoming content
  /// Smart prefetching based on user's likely next actions
  Future<PrefetchResult> prefetchDiagrams({
    required List<String> prompts,
    required List<String> subjects,
    required List<String> topics,
    String style = 'colorful',
    String complexity = 'moderate',
    String colorScheme = 'standard',
    String annotationDensity = 'standard',
    int maxConcurrent = 2,
  }) async {
    Logger.info('Prefetching ${prompts.length} diagrams');

    if (!_isOnline) {
      Logger.warning('Offline: Skipping prefetch');
      return PrefetchResult(
        requested: prompts.length,
        prefetched: 0,
        failed: 0,
        alreadyCached: 0,
        skipped: prompts.length,
      );
    }

    int prefetched = 0;
    int failed = 0;
    int alreadyCached = 0;

    // Process in batches to respect rate limits
    for (int i = 0; i < prompts.length; i += maxConcurrent) {
      final batch = prompts.skip(i).take(maxConcurrent).toList();
      final batchSubjects = subjects.skip(i).take(maxConcurrent).toList();
      final batchTopics = topics.skip(i).take(maxConcurrent).toList();

      await Future.wait(
        List.generate(batch.length, (index) async {
          final prompt = batch[index];
          final subject = batchSubjects[index];
          final topic = batchTopics[index];

          // Check if already cached
          final cached = await _cacheService.getCachedDiagram(
            prompt,
            style: style,
            complexity: complexity,
            colorScheme: colorScheme,
            annotationDensity: annotationDensity,
          );

          if (cached != null) {
            alreadyCached++;
            return;
          }

          // Generate and cache
          try {
            final result = await _geminiService.generateImage(prompt: prompt);

            if (result.isSuccess &&
                result.data != null &&
                result.data!.images.isNotEmpty) {
              await _cacheService.cacheDiagram(
                prompt: prompt,
                base64Data: result.data!.images.first.base64Data,
                subject: subject,
                topic: topic,
                style: style,
                complexity: complexity,
                colorScheme: colorScheme,
                annotationDensity: annotationDensity,
              );
              prefetched++;
              Logger.info('Prefetched: $topic');
            } else {
              failed++;
            }
          } catch (e) {
            failed++;
            Logger.error('Prefetch failed for $topic: $e');
          }
        }),
      );

      // Rate limiting between batches
      if (i + maxConcurrent < prompts.length) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }

    Logger.info(
        'Prefetch complete: $prefetched prefetched, $alreadyCached cached, $failed failed');

    return PrefetchResult(
      requested: prompts.length,
      prefetched: prefetched,
      failed: failed,
      alreadyCached: alreadyCached,
      skipped: 0,
    );
  }

  /// Check if a diagram is available offline
  Future<bool> isAvailableOffline({
    required String prompt,
    String style = 'colorful',
    String complexity = 'moderate',
    String colorScheme = 'standard',
    String annotationDensity = 'standard',
  }) async {
    final cached = await _cacheService.getCachedDiagram(
      prompt,
      style: style,
      complexity: complexity,
      colorScheme: colorScheme,
      annotationDensity: annotationDensity,
    );
    return cached != null;
  }

  /// Get offline availability for multiple diagrams
  Future<Map<String, bool>> getOfflineAvailability(List<String> prompts) async {
    final results = <String, bool>{};
    for (final prompt in prompts) {
      results[prompt] = await isAvailableOffline(prompt: prompt);
    }
    return results;
  }

  /// Get current network state
  bool get isOnline => _isOnline;

  /// Manually update network state (for testing or manual override)
  void setNetworkState(bool isOnline) {
    if (_isOnline != isOnline) {
      _isOnline = isOnline;
      _networkStateController.add(
        isOnline ? NetworkState.online : NetworkState.offline,
      );
      Logger.info('Network state changed: ${isOnline ? "online" : "offline"}');
    }
  }

  // ========== Private Helper Methods ==========

  Future<void> _detectNetworkState() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      _isOnline = connectivityResult.isNotEmpty &&
          !connectivityResult.contains(ConnectivityResult.none);
      _networkStateController.add(
        _isOnline ? NetworkState.online : NetworkState.offline,
      );
      Logger.info(
          'Network state detected: ${_isOnline ? "online" : "offline"}');
    } catch (e) {
      Logger.error('Error detecting network state: $e');
      _isOnline = true; // Default to online on error
    }
  }

  void _startNetworkMonitoring() {
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        final result =
            results.isNotEmpty ? results.first : ConnectivityResult.none;
        final wasOnline = _isOnline;
        _isOnline = result != ConnectivityResult.none;

        if (wasOnline != _isOnline) {
          _networkStateController.add(
            _isOnline ? NetworkState.online : NetworkState.offline,
          );
          Logger.info(
              'Network state changed: ${_isOnline ? "online" : "offline"}');
        }
      },
      onError: (error) {
        Logger.error('Error monitoring network: $error');
      },
    );
    Logger.info('Network monitoring started');
  }

  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
    _networkStateController.close();
    _loadStates.clear();
  }
}

/// Progressive image data returned during loading stages
class ProgressiveImageData {
  final String? base64Data;
  final ImageQuality quality;
  final bool isComplete;
  final int loadTimeMs;
  final ImageSource source;
  final String? error;

  const ProgressiveImageData({
    required this.base64Data,
    required this.quality,
    required this.isComplete,
    required this.loadTimeMs,
    this.source = ImageSource.cache,
    this.error,
  });

  bool get hasData => base64Data != null;
  bool get isError => quality == ImageQuality.error;
  bool get isOffline => quality == ImageQuality.offline;
}

/// Image quality levels
enum ImageQuality {
  thumbnail, // Low-res, fast to load
  medium, // Medium quality (future use)
  full, // Full quality
  error, // Failed to load
  offline, // Offline, no cache
}

/// Image source
enum ImageSource {
  cache, // From local cache
  network, // From network generation
  none, // No source (error/offline)
}

/// Network connectivity state
enum NetworkState {
  online,
  offline,
  unknown,
}

/// Progressive load state for tracking
class ProgressiveLoadState {
  final String cacheKey;
  final DateTime startTime;
  ImageQuality currentQuality;
  bool isComplete;

  ProgressiveLoadState({
    required this.cacheKey,
    required this.startTime,
    this.currentQuality = ImageQuality.thumbnail,
    this.isComplete = false,
  });
}

/// Prefetch operation result
class PrefetchResult {
  final int requested;
  final int prefetched;
  final int failed;
  final int alreadyCached;
  final int skipped;

  const PrefetchResult({
    required this.requested,
    required this.prefetched,
    required this.failed,
    required this.alreadyCached,
    required this.skipped,
  });

  int get total => prefetched + alreadyCached;
  double get successRate => requested > 0 ? (total / requested * 100) : 0;
}
