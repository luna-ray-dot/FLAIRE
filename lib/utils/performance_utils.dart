import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'dart:async';

// =============================================================================
// PERFORMANCE UTILITIES
// Helpers for optimizing widget rebuilds, lazy loading, and memory management
// =============================================================================

/// Selector-based rebuild optimization (like Consumer but more granular)
class SelectiveBuilder<T> extends StatefulWidget {
  const SelectiveBuilder({
    super.key,
    required this.value,
    required this.selector,
    required this.builder,
    this.child,
  });

  final T value;
  final Object? Function(T) selector;
  final Widget Function(BuildContext, T, Widget?) builder;
  final Widget? child;

  @override
  State<SelectiveBuilder<T>> createState() => _SelectiveBuilderState<T>();
}

class _SelectiveBuilderState<T> extends State<SelectiveBuilder<T>> {
  Object? _previousSelection;

  @override
  void initState() {
    super.initState();
    _previousSelection = widget.selector(widget.value);
  }

  @override
  void didUpdateWidget(SelectiveBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newSelection = widget.selector(widget.value);
    if (newSelection != _previousSelection) {
      _previousSelection = newSelection;
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, widget.value, widget.child);
  }
}

/// Debounced widget rebuilds
class DebouncedBuilder extends StatefulWidget {
  const DebouncedBuilder({
    super.key,
    required this.duration,
    required this.builder,
    this.trigger,
  });

  final Duration duration;
  final Widget Function(BuildContext) builder;
  final Object? trigger;

  @override
  State<DebouncedBuilder> createState() => _DebouncedBuilderState();
}

class _DebouncedBuilderState extends State<DebouncedBuilder> {
  Timer? _debounceTimer;
  bool _shouldRebuild = true;

  @override
  void didUpdateWidget(DebouncedBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) {
      _debounceTimer?.cancel();
      _shouldRebuild = false;
      _debounceTimer = Timer(widget.duration, () {
        if (mounted) {
          setState(() => _shouldRebuild = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_shouldRebuild) {
      return widget.builder(context);
    }
    return const SizedBox.shrink();
  }
}

/// Throttled widget rebuilds
class ThrottledBuilder extends StatefulWidget {
  const ThrottledBuilder({
    super.key,
    required this.duration,
    required this.builder,
    this.trigger,
    this.child,
  });

  final Duration duration;
  final Widget Function(BuildContext, Widget?) builder;
  final Object? trigger;
  final Widget? child;

  @override
  State<ThrottledBuilder> createState() => _ThrottledBuilderState();
}

class _ThrottledBuilderState extends State<ThrottledBuilder> {
  DateTime? _lastBuild;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    if (_lastBuild == null || now.difference(_lastBuild!) > widget.duration) {
      _lastBuild = now;
      return widget.builder(context, widget.child);
    }

    // Schedule a rebuild after the throttle duration
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Future.delayed(widget.duration, () {
          if (mounted) setState(() {});
        });
      }
    });

    return widget.builder(context, widget.child);
  }
}

/// Value listenable builder with shouldRebuild optimization
class OptimizedValueListenableBuilder<T> extends StatefulWidget {
  const OptimizedValueListenableBuilder({
    super.key,
    required this.valueListenable,
    required this.builder,
    this.shouldRebuild,
    this.child,
  });

  final ValueListenable<T> valueListenable;
  final Widget Function(BuildContext, T, Widget?) builder;
  final bool Function(T previous, T current)? shouldRebuild;
  final Widget? child;

  @override
  State<OptimizedValueListenableBuilder<T>> createState() =>
      _OptimizedValueListenableBuilderState<T>();
}

class _OptimizedValueListenableBuilderState<T>
    extends State<OptimizedValueListenableBuilder<T>> {
  late T _value;

  @override
  void initState() {
    super.initState();
    _value = widget.valueListenable.value;
    widget.valueListenable.addListener(_onValueChanged);
  }

  @override
  void didUpdateWidget(OptimizedValueListenableBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.valueListenable != widget.valueListenable) {
      oldWidget.valueListenable.removeListener(_onValueChanged);
      _value = widget.valueListenable.value;
      widget.valueListenable.addListener(_onValueChanged);
    }
  }

  @override
  void dispose() {
    widget.valueListenable.removeListener(_onValueChanged);
    super.dispose();
  }

  void _onValueChanged() {
    final newValue = widget.valueListenable.value;
    final shouldRebuild = widget.shouldRebuild?.call(_value, newValue) ?? true;

    if (shouldRebuild && mounted) {
      setState(() => _value = newValue);
    } else {
      _value = newValue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _value, widget.child);
  }
}

// =============================================================================
// LAZY INITIALIZATION
// =============================================================================

/// Lazy widget that builds only when visible
class LazyBuilder extends StatefulWidget {
  const LazyBuilder({
    super.key,
    required this.builder,
    this.placeholder,
    this.maintainState = false,
  });

  final WidgetBuilder builder;
  final Widget? placeholder;
  final bool maintainState;

  @override
  State<LazyBuilder> createState() => _LazyBuilderState();
}

class _LazyBuilderState extends State<LazyBuilder> {
  bool _isBuilt = false;
  Widget? _cachedWidget;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _isBuilt = true;
          if (widget.maintainState) {
            _cachedWidget = widget.builder(context);
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isBuilt) {
      return widget.placeholder ?? const SizedBox.shrink();
    }

    if (widget.maintainState && _cachedWidget != null) {
      return _cachedWidget!;
    }

    return widget.builder(context);
  }
}

/// Conditional builder that avoids unnecessary widget creation
class ConditionalBuilder extends StatelessWidget {
  const ConditionalBuilder({
    super.key,
    required this.condition,
    required this.ifTrue,
    this.ifFalse,
  });

  final bool condition;
  final WidgetBuilder ifTrue;
  final WidgetBuilder? ifFalse;

  @override
  Widget build(BuildContext context) {
    if (condition) {
      return ifTrue(context);
    }
    return ifFalse?.call(context) ?? const SizedBox.shrink();
  }
}

// =============================================================================
// EFFICIENT LIST BUILDERS
// =============================================================================

/// ListView with automatic pagination and infinite scroll
class InfiniteListView<T> extends StatefulWidget {
  const InfiniteListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.onLoadMore,
    this.hasMore = true,
    this.loadingWidget,
    this.emptyWidget,
    this.errorWidget,
    this.threshold = 200,
    this.separatorBuilder,
    this.padding,
    this.physics,
    this.controller,
  });

  final List<T> items;
  final Widget Function(BuildContext, T, int) itemBuilder;
  final Future<void> Function() onLoadMore;
  final bool hasMore;
  final Widget? loadingWidget;
  final Widget? emptyWidget;
  final Widget Function(Object)? errorWidget;
  final double threshold;
  final Widget Function(BuildContext, int)? separatorBuilder;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final ScrollController? controller;

  @override
  State<InfiniteListView<T>> createState() => _InfiniteListViewState<T>();
}

class _InfiniteListViewState<T> extends State<InfiniteListView<T>> {
  late ScrollController _scrollController;
  bool _isLoading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scrollController = widget.controller ?? ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - widget.threshold) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !widget.hasMore) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await widget.onLoadMore();
    } catch (e) {
      _error = e;
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty && !_isLoading) {
      return widget.emptyWidget ?? const Center(child: Text('No items'));
    }

    final itemCount =
        widget.items.length + (_isLoading || widget.hasMore ? 1 : 0);

    return ListView.separated(
      controller: _scrollController,
      padding: widget.padding,
      physics: widget.physics,
      itemCount: itemCount,
      separatorBuilder:
          widget.separatorBuilder ?? (_, __) => const SizedBox.shrink(),
      itemBuilder: (context, index) {
        if (index >= widget.items.length) {
          if (_error != null && widget.errorWidget != null) {
            return widget.errorWidget!(_error!);
          }
          return widget.loadingWidget ??
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              );
        }
        return widget.itemBuilder(context, widget.items[index], index);
      },
    );
  }
}

/// Sliver list with repaint boundary optimization
class OptimizedSliverList extends StatelessWidget {
  const OptimizedSliverList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.addRepaintBoundaries = true,
    this.addAutomaticKeepAlives = true,
  });

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final bool addRepaintBoundaries;
  final bool addAutomaticKeepAlives;

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          Widget child = itemBuilder(context, index);

          if (addRepaintBoundaries) {
            child = RepaintBoundary(child: child);
          }

          if (addAutomaticKeepAlives) {
            child = AutomaticKeepAlive(child: child);
          }

          return child;
        },
        childCount: itemCount,
        addRepaintBoundaries: false, // We handle this manually
        addAutomaticKeepAlives: false, // We handle this manually
      ),
    );
  }
}

// =============================================================================
// CACHING WIDGETS
// =============================================================================

/// Widget cache that prevents rebuilds
class CachedWidget extends StatefulWidget {
  const CachedWidget({
    super.key,
    required this.cacheKey,
    required this.builder,
  });

  final Object cacheKey;
  final WidgetBuilder builder;

  /// Clear the widget cache
  /// Usage: CachedWidget.clearCache() or CachedWidget.clearCache(specificKey)
  static void clearCache([Object? key]) {
    if (key != null) {
      _CachedWidgetState._cache.remove(key);
    } else {
      _CachedWidgetState._cache.clear();
    }
  }

  @override
  State<CachedWidget> createState() => _CachedWidgetState();
}

class _CachedWidgetState extends State<CachedWidget> {
  static final Map<Object, Widget> _cache = {};

  @override
  Widget build(BuildContext context) {
    return _cache.putIfAbsent(
      widget.cacheKey,
      () => widget.builder(context),
    );
  }
}

/// Expensive computation memoization
class MemoizedBuilder<T> extends StatefulWidget {
  const MemoizedBuilder({
    super.key,
    required this.compute,
    required this.builder,
    required this.dependencies,
  });

  final T Function() compute;
  final Widget Function(BuildContext, T) builder;
  final List<Object?> dependencies;

  @override
  State<MemoizedBuilder<T>> createState() => _MemoizedBuilderState<T>();
}

class _MemoizedBuilderState<T> extends State<MemoizedBuilder<T>> {
  late T _value;
  late List<Object?> _previousDeps;

  @override
  void initState() {
    super.initState();
    _value = widget.compute();
    _previousDeps = List.from(widget.dependencies);
  }

  @override
  void didUpdateWidget(MemoizedBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_listEquals(widget.dependencies, _previousDeps)) {
      _value = widget.compute();
      _previousDeps = List.from(widget.dependencies);
    }
  }

  bool _listEquals(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _value);
  }
}

// =============================================================================
// PERFORMANCE MONITORING
// =============================================================================

/// Frame callback tracker for performance analysis
class PerformanceOverlay extends StatefulWidget {
  const PerformanceOverlay({
    super.key,
    required this.child,
    this.enabled = true,
    this.showFps = true,
    this.showMemory = false,
  });

  final Widget child;
  final bool enabled;
  final bool showFps;
  final bool showMemory;

  @override
  State<PerformanceOverlay> createState() => _PerformanceOverlayState();
}

class _PerformanceOverlayState extends State<PerformanceOverlay> {
  int _frameCount = 0;
  double _fps = 0;
  DateTime _lastUpdate = DateTime.now();
  Timer? _fpsTimer;

  @override
  void initState() {
    super.initState();
    if (widget.enabled && widget.showFps) {
      _startFpsCounter();
    }
  }

  void _startFpsCounter() {
    _fpsTimer?.cancel();
    _fpsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        final now = DateTime.now();
        final elapsed = now.difference(_lastUpdate).inMilliseconds;
        setState(() {
          _fps = (_frameCount * 1000) / elapsed;
          _frameCount = 0;
          _lastUpdate = now;
        });
      }
    });

    SchedulerBinding.instance.addPersistentFrameCallback((_) {
      _frameCount++;
    });
  }

  @override
  void dispose() {
    _fpsTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return Stack(
      children: [
        widget.child,
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.showFps)
                  Text(
                    '${_fps.toStringAsFixed(1)} FPS',
                    style: TextStyle(
                      color: _fps >= 55
                          ? Colors.green
                          : _fps >= 30
                              ? Colors.yellow
                              : Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// REPAINT BOUNDARY HELPERS
// =============================================================================

/// Smart repaint boundary that only wraps expensive widgets
class SmartRepaintBoundary extends StatelessWidget {
  const SmartRepaintBoundary({
    super.key,
    required this.child,
    this.isExpensive = true,
  });

  final Widget child;
  final bool isExpensive;

  @override
  Widget build(BuildContext context) {
    if (isExpensive) {
      return RepaintBoundary(child: child);
    }
    return child;
  }
}

/// Isolate expensive paint operations
class IsolatedPaint extends StatelessWidget {
  const IsolatedPaint({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: child,
    );
  }
}

// =============================================================================
// EXTENSIONS
// =============================================================================

extension PerformanceExtensions on Widget {
  /// Wrap with RepaintBoundary
  Widget withRepaintBoundary() => RepaintBoundary(child: this);

  /// Wrap with AutomaticKeepAlive
  Widget withKeepAlive() => AutomaticKeepAlive(child: this);

  /// Wrap with both for list items
  Widget optimizedForList() => RepaintBoundary(
        child: AutomaticKeepAlive(child: this),
      );
}

/// Helper to measure widget build time
class BuildTimeTracker {
  static final Map<String, List<int>> _buildTimes = {};

  static void startBuild(String widgetName) {
    _buildTimes[widgetName] ??= [];
    _buildTimes[widgetName]!.add(DateTime.now().microsecondsSinceEpoch);
  }

  static void endBuild(String widgetName) {
    final times = _buildTimes[widgetName];
    if (times != null && times.isNotEmpty) {
      final start = times.last;
      times[times.length - 1] = DateTime.now().microsecondsSinceEpoch - start;
    }
  }

  static double getAverageBuildTime(String widgetName) {
    final times = _buildTimes[widgetName];
    if (times == null || times.isEmpty) return 0;
    return times.reduce((a, b) => a + b) / times.length / 1000; // ms
  }

  static Map<String, double> getAllAverages() {
    return {
      for (final entry in _buildTimes.entries)
        entry.key: getAverageBuildTime(entry.key),
    };
  }

  static void clear([String? widgetName]) {
    if (widgetName != null) {
      _buildTimes.remove(widgetName);
    } else {
      _buildTimes.clear();
    }
  }
}
