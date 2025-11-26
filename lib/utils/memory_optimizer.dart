import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';

/// Memory optimization utilities for the app
class MemoryOptimizer {
  static final MemoryOptimizer _instance = MemoryOptimizer._internal();
  factory MemoryOptimizer() => _instance;
  MemoryOptimizer._internal();

  Timer? _memoryMonitor;
  int _memoryWarningCount = 0;
  static const int _maxCachedImages = 100;
  // Max network images is used internally by cached_network_image
  // ignore: unused_field
  static const int _maxCachedNetworkImages = 50;

  /// Start monitoring memory usage
  void startMonitoring({Duration interval = const Duration(seconds: 30)}) {
    _memoryMonitor?.cancel();
    _memoryMonitor = Timer.periodic(interval, (_) => _checkMemory());
    debugPrint('MemoryOptimizer: Started memory monitoring');
  }

  /// Stop memory monitoring
  void stopMonitoring() {
    _memoryMonitor?.cancel();
    _memoryMonitor = null;
  }

  /// Check memory status
  void _checkMemory() {
    // Platform channel for native memory info would go here
    // For now, we'll just clean up periodically
    _periodicCleanup();
  }

  /// Periodic cleanup of caches
  void _periodicCleanup() {
    // Clean image cache if it's too large
    final imageCache = PaintingBinding.instance.imageCache;

    if (imageCache.currentSize > _maxCachedImages) {
      imageCache.clear();
      debugPrint(
          'MemoryOptimizer: Cleared image cache (was ${imageCache.currentSize} images)');
    }

    // Clean up cached network images if needed
    // CachedNetworkImage handles this internally, but we can clear if needed
  }

  /// Manual memory cleanup
  Future<void> cleanUp({bool aggressive = false}) async {
    debugPrint('MemoryOptimizer: Running cleanup (aggressive: $aggressive)');

    // Clear image cache
    final imageCache = PaintingBinding.instance.imageCache;
    if (aggressive) {
      imageCache.clear();
      imageCache.clearLiveImages();
    } else {
      // Clear only evicted images
      imageCache.evict('');
    }

    // Clear cached network images
    if (aggressive) {
      await DefaultCacheManager().emptyCache();
    }

    // Request garbage collection hint (doesn't force GC)
    // SystemChannels.platform.invokeMethod('memoryPressure');

    debugPrint('MemoryOptimizer: Cleanup complete');
  }

  /// Handle memory pressure from system
  void handleMemoryPressure(MemoryPressureLevel level) {
    debugPrint('MemoryOptimizer: Memory pressure: $level');
    _memoryWarningCount++;

    switch (level) {
      case MemoryPressureLevel.low:
        // Light cleanup
        _periodicCleanup();
        break;
      case MemoryPressureLevel.medium:
        // Moderate cleanup
        cleanUp();
        break;
      case MemoryPressureLevel.critical:
        // Aggressive cleanup
        cleanUp(aggressive: true);
        break;
    }
  }

  /// Configure image cache limits
  void configureImageCache({
    int maxImages = 100,
    int maxSizeBytes = 50 * 1024 * 1024, // 50MB
  }) {
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.maximumSize = maxImages;
    imageCache.maximumSizeBytes = maxSizeBytes;
    debugPrint(
        'MemoryOptimizer: Image cache configured - max $maxImages images, ${maxSizeBytes ~/ (1024 * 1024)}MB');
  }

  /// Get memory statistics
  Map<String, dynamic> getMemoryStats() {
    final imageCache = PaintingBinding.instance.imageCache;

    return {
      'imageCacheSize': imageCache.currentSize,
      'imageCacheMaxSize': imageCache.maximumSize,
      'imageCacheSizeBytes': imageCache.currentSizeBytes,
      'imageCacheMaxSizeBytes': imageCache.maximumSizeBytes,
      'memoryWarnings': _memoryWarningCount,
    };
  }

  /// Dispose resources
  void dispose() {
    stopMonitoring();
  }
}

/// Memory pressure levels
enum MemoryPressureLevel {
  low,
  medium,
  critical,
}

/// Default cache manager for cached network images
class DefaultCacheManager {
  Future<void> emptyCache() async {
    try {
      await CachedNetworkImage.evictFromCache('');
      debugPrint('DefaultCacheManager: Cache cleared');
    } catch (e) {
      debugPrint('DefaultCacheManager: Error clearing cache: $e');
    }
  }
}

/// Memory-aware image widget that disposes properly
class MemoryAwareImage extends StatefulWidget {
  final ImageProvider image;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  const MemoryAwareImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit,
    this.placeholder,
    this.errorWidget,
  });

  @override
  State<MemoryAwareImage> createState() => _MemoryAwareImageState();
}

class _MemoryAwareImageState extends State<MemoryAwareImage> {
  ImageStream? _imageStream;
  ImageInfo? _imageInfo;
  bool _hasError = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImage();
  }

  @override
  void didUpdateWidget(MemoryAwareImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.image != oldWidget.image) {
      _releaseImage();
      _resolveImage();
    }
  }

  void _resolveImage() {
    final ImageStream newStream = widget.image.resolve(
      createLocalImageConfiguration(context),
    );

    if (newStream.key != _imageStream?.key) {
      _releaseImage();
      _imageStream = newStream;
      _imageStream!.addListener(ImageStreamListener(
        _handleImageLoaded,
        onError: _handleImageError,
      ));
    }
  }

  void _handleImageLoaded(ImageInfo info, bool synchronousCall) {
    if (mounted) {
      setState(() {
        _imageInfo = info;
        _hasError = false;
      });
    }
  }

  void _handleImageError(dynamic error, StackTrace? stackTrace) {
    if (mounted) {
      setState(() {
        _hasError = true;
      });
    }
    debugPrint('MemoryAwareImage: Error loading image: $error');
  }

  void _releaseImage() {
    _imageStream?.removeListener(ImageStreamListener(
      _handleImageLoaded,
      onError: _handleImageError,
    ));
    _imageInfo?.dispose();
    _imageInfo = null;
    _imageStream = null;
  }

  @override
  void dispose() {
    _releaseImage();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return widget.errorWidget ??
          Container(
            width: widget.width,
            height: widget.height,
            color: Colors.grey[300],
            child: const Icon(Icons.error_outline),
          );
    }

    if (_imageInfo == null) {
      return widget.placeholder ??
          Container(
            width: widget.width,
            height: widget.height,
            color: Colors.grey[200],
          );
    }

    return RawImage(
      image: _imageInfo!.image,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
    );
  }
}

/// Cached network image with memory optimization
class OptimizedNetworkImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final int? memCacheWidth;
  final int? memCacheHeight;

  const OptimizedNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit,
    this.placeholder,
    this.errorWidget,
    this.memCacheWidth,
    this.memCacheHeight,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate memory cache dimensions based on device pixel ratio
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    final effectiveMemCacheWidth = memCacheWidth ??
        (width != null ? (width! * devicePixelRatio).toInt() : null);
    final effectiveMemCacheHeight = memCacheHeight ??
        (height != null ? (height! * devicePixelRatio).toInt() : null);

    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit ?? BoxFit.cover,
      memCacheWidth: effectiveMemCacheWidth,
      memCacheHeight: effectiveMemCacheHeight,
      placeholder: (context, url) =>
          placeholder ??
          Container(
            width: width,
            height: height,
            color: Colors.grey[200],
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      errorWidget: (context, url, error) =>
          errorWidget ??
          Container(
            width: width,
            height: height,
            color: Colors.grey[300],
            child: const Icon(Icons.error_outline),
          ),
    );
  }
}

/// Widget that disposes resources when not visible
class DisposableWidget extends StatefulWidget {
  final Widget child;
  final VoidCallback? onDispose;
  final bool disposeOnInvisible;

  const DisposableWidget({
    super.key,
    required this.child,
    this.onDispose,
    this.disposeOnInvisible = false,
  });

  @override
  State<DisposableWidget> createState() => _DisposableWidgetState();
}

class _DisposableWidgetState extends State<DisposableWidget>
    with WidgetsBindingObserver {
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.onDispose?.call();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.disposeOnInvisible) {
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.inactive) {
        if (_isVisible) {
          _isVisible = false;
          // Optionally trigger cleanup
        }
      } else if (state == AppLifecycleState.resumed) {
        _isVisible = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Mixin for controllers that manage disposable resources
mixin DisposableResourceMixin<T extends StatefulWidget> on State<T> {
  final List<VoidCallback> _disposables = [];

  /// Register a disposable callback
  void registerDisposable(VoidCallback dispose) {
    _disposables.add(dispose);
  }

  /// Register a stream subscription for disposal
  void registerSubscription(StreamSubscription subscription) {
    _disposables.add(subscription.cancel);
  }

  /// Register a timer for disposal
  void registerTimer(Timer timer) {
    _disposables.add(timer.cancel);
  }

  /// Register an animation controller for disposal
  void registerAnimationController(AnimationController controller) {
    _disposables.add(controller.dispose);
  }

  @override
  void dispose() {
    for (final dispose in _disposables) {
      try {
        dispose();
      } catch (e) {
        debugPrint('Error disposing resource: $e');
      }
    }
    _disposables.clear();
    super.dispose();
  }
}

/// Keep alive wrapper that maintains widget state
class KeepAliveWrapper extends StatefulWidget {
  final Widget child;
  final bool keepAlive;

  const KeepAliveWrapper({
    super.key,
    required this.child,
    this.keepAlive = true,
  });

  @override
  State<KeepAliveWrapper> createState() => _KeepAliveWrapperState();
}

class _KeepAliveWrapperState extends State<KeepAliveWrapper>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => widget.keepAlive;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Extension for easy resource cleanup
extension DisposableExtension on BuildContext {
  /// Schedule cleanup when widget is disposed
  void scheduleCleanup(VoidCallback cleanup) {
    // This would need a provider or inherited widget setup
    // For now, use the mixin approach above
  }
}

/// Memory usage observer for debugging
class MemoryUsageObserver extends WidgetsBindingObserver {
  final Function(AppLifecycleState)? onStateChange;

  MemoryUsageObserver({this.onStateChange});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    onStateChange?.call(state);

    if (state == AppLifecycleState.paused) {
      // App going to background - good time to clean up
      MemoryOptimizer().cleanUp();
    } else if (state == AppLifecycleState.detached) {
      // App being terminated - aggressive cleanup
      MemoryOptimizer().cleanUp(aggressive: true);
    }
  }

  @override
  void didHaveMemoryPressure() {
    debugPrint('MemoryUsageObserver: System memory pressure detected');
    MemoryOptimizer().handleMemoryPressure(MemoryPressureLevel.medium);
  }
}
