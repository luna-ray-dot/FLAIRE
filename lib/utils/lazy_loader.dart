import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'dart:async';

/// Lazy loading utilities for deferred initialization
class LazyLoader<T> {
  final Future<T> Function() _initializer;
  T? _value;
  bool _isLoading = false;
  Completer<T>? _completer;
  Object? _error;

  LazyLoader(this._initializer);

  /// Check if value is loaded
  bool get isLoaded => _value != null;

  /// Check if currently loading
  bool get isLoading => _isLoading;

  /// Check if there was an error
  bool get hasError => _error != null;

  /// Get error if any
  Object? get error => _error;

  /// Get value synchronously (null if not loaded)
  T? get valueOrNull => _value;

  /// Get value asynchronously (loads if needed)
  Future<T> get value async {
    if (_value != null) return _value!;

    if (_isLoading && _completer != null) {
      return _completer!.future;
    }

    _isLoading = true;
    _completer = Completer<T>();
    _error = null;

    try {
      _value = await _initializer();
      _completer!.complete(_value);
      return _value!;
    } catch (e) {
      _error = e;
      _completer!.completeError(e);
      rethrow;
    } finally {
      _isLoading = false;
    }
  }

  /// Force reload
  Future<T> reload() async {
    _value = null;
    _error = null;
    return value;
  }

  /// Clear cached value
  void clear() {
    _value = null;
    _error = null;
  }
}

/// Lazy initialized singleton pattern
class LazySingleton<T> {
  static final Map<Type, dynamic> _instances = {};
  static final Map<Type, Future<dynamic>> _pending = {};

  /// Get or create singleton instance
  static Future<T> get<T>(Future<T> Function() creator) async {
    if (_instances.containsKey(T)) {
      return _instances[T] as T;
    }

    if (_pending.containsKey(T)) {
      return await _pending[T] as T;
    }

    final future = creator();
    _pending[T] = future;

    try {
      final instance = await future;
      _instances[T] = instance;
      return instance;
    } finally {
      _pending.remove(T);
    }
  }

  /// Check if instance exists
  static bool has<T>() => _instances.containsKey(T);

  /// Clear instance
  static void clear<T>() => _instances.remove(T);

  /// Clear all instances
  static void clearAll() => _instances.clear();
}

/// Widget that defers building until after first frame
class DeferredBuilder extends StatefulWidget {
  final WidgetBuilder builder;
  final Widget? placeholder;
  final Duration? delay;

  const DeferredBuilder({
    super.key,
    required this.builder,
    this.placeholder,
    this.delay,
  });

  @override
  State<DeferredBuilder> createState() => _DeferredBuilderState();
}

class _DeferredBuilderState extends State<DeferredBuilder> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _scheduleLoad();
  }

  void _scheduleLoad() {
    if (widget.delay != null) {
      Future.delayed(widget.delay!, _markReady);
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) => _markReady());
    }
  }

  void _markReady() {
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return widget.placeholder ?? const SizedBox.shrink();
    }
    return widget.builder(context);
  }
}

/// Lazy load data with FutureBuilder pattern
class LazyFutureBuilder<T> extends StatefulWidget {
  final Future<T> Function() future;
  final Widget Function(BuildContext, T) builder;
  final Widget Function(BuildContext)? loadingBuilder;
  final Widget Function(BuildContext, Object)? errorBuilder;
  final bool loadImmediately;

  const LazyFutureBuilder({
    super.key,
    required this.future,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
    this.loadImmediately = true,
  });

  @override
  State<LazyFutureBuilder<T>> createState() => _LazyFutureBuilderState<T>();
}

class _LazyFutureBuilderState<T> extends State<LazyFutureBuilder<T>> {
  late final LazyLoader<T> _loader;

  @override
  void initState() {
    super.initState();
    _loader = LazyLoader(widget.future);
    if (widget.loadImmediately) {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      await _loader.value;
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loader.hasError) {
      return widget.errorBuilder?.call(context, _loader.error!) ??
          Center(child: Text('Error: ${_loader.error}'));
    }

    if (!_loader.isLoaded) {
      return widget.loadingBuilder?.call(context) ??
          const Center(child: CircularProgressIndicator());
    }

    return widget.builder(context, _loader.valueOrNull as T);
  }
}

/// Paginated lazy list
class PaginatedLazyList<T> extends StatefulWidget {
  final Future<List<T>> Function(int page) loader;
  final Widget Function(BuildContext, T, int) itemBuilder;
  final Widget? loadingWidget;
  final Widget? endWidget;
  final Widget? emptyWidget;
  final int initialPage;
  final int pageSize;
  final ScrollController? scrollController;
  final double loadMoreThreshold;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;

  const PaginatedLazyList({
    super.key,
    required this.loader,
    required this.itemBuilder,
    this.loadingWidget,
    this.endWidget,
    this.emptyWidget,
    this.initialPage = 0,
    this.pageSize = 20,
    this.scrollController,
    this.loadMoreThreshold = 200,
    this.padding,
    this.shrinkWrap = false,
  });

  @override
  State<PaginatedLazyList<T>> createState() => _PaginatedLazyListState<T>();
}

class _PaginatedLazyListState<T> extends State<PaginatedLazyList<T>> {
  final List<T> _items = [];
  late ScrollController _scrollController;
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _scrollController = widget.scrollController ?? ScrollController();
    _scrollController.addListener(_onScroll);
    _loadMore();
  }

  @override
  void dispose() {
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - widget.loadMoreThreshold) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final newItems = await widget.loader(_currentPage);

      if (mounted) {
        setState(() {
          _items.addAll(newItems);
          _currentPage++;
          _hasMore = newItems.length >= widget.pageSize;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> refresh() async {
    setState(() {
      _items.clear();
      _currentPage = widget.initialPage;
      _hasMore = true;
      _error = null;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _isLoading) {
      return widget.loadingWidget ??
          const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty && _error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Error: $_error'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: refresh,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return widget.emptyWidget ?? const Center(child: Text('No items'));
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.builder(
        controller: _scrollController,
        padding: widget.padding,
        shrinkWrap: widget.shrinkWrap,
        itemCount: _items.length + (_hasMore || _isLoading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            if (_isLoading) {
              return widget.loadingWidget ??
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
            }
            return widget.endWidget ?? const SizedBox.shrink();
          }
          return widget.itemBuilder(context, _items[index], index);
        },
      ),
    );
  }
}

/// Grid variant of paginated lazy list
class PaginatedLazyGrid<T> extends StatefulWidget {
  final Future<List<T>> Function(int page) loader;
  final Widget Function(BuildContext, T, int) itemBuilder;
  final SliverGridDelegate gridDelegate;
  final Widget? loadingWidget;
  final Widget? endWidget;
  final Widget? emptyWidget;
  final int initialPage;
  final int pageSize;
  final ScrollController? scrollController;
  final double loadMoreThreshold;
  final EdgeInsetsGeometry? padding;

  const PaginatedLazyGrid({
    super.key,
    required this.loader,
    required this.itemBuilder,
    required this.gridDelegate,
    this.loadingWidget,
    this.endWidget,
    this.emptyWidget,
    this.initialPage = 0,
    this.pageSize = 20,
    this.scrollController,
    this.loadMoreThreshold = 200,
    this.padding,
  });

  @override
  State<PaginatedLazyGrid<T>> createState() => _PaginatedLazyGridState<T>();
}

class _PaginatedLazyGridState<T> extends State<PaginatedLazyGrid<T>> {
  final List<T> _items = [];
  late ScrollController _scrollController;
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _scrollController = widget.scrollController ?? ScrollController();
    _scrollController.addListener(_onScroll);
    _loadMore();
  }

  @override
  void dispose() {
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - widget.loadMoreThreshold) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) return;

    setState(() => _isLoading = true);

    try {
      final newItems = await widget.loader(_currentPage);

      if (mounted) {
        setState(() {
          _items.addAll(newItems);
          _currentPage++;
          _hasMore = newItems.length >= widget.pageSize;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> refresh() async {
    setState(() {
      _items.clear();
      _currentPage = widget.initialPage;
      _hasMore = true;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _isLoading) {
      return widget.loadingWidget ??
          const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return widget.emptyWidget ?? const Center(child: Text('No items'));
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: GridView.builder(
        controller: _scrollController,
        padding: widget.padding,
        gridDelegate: widget.gridDelegate,
        itemCount: _items.length,
        itemBuilder: (context, index) {
          return widget.itemBuilder(context, _items[index], index);
        },
      ),
    );
  }
}

/// Intersection observer for lazy loading
class LazyVisibility extends StatefulWidget {
  final Widget child;
  final Widget? placeholder;
  final VoidCallback? onVisible;
  final VoidCallback? onHidden;
  final bool loadOnce;
  final Duration delay;

  const LazyVisibility({
    super.key,
    required this.child,
    this.placeholder,
    this.onVisible,
    this.onHidden,
    this.loadOnce = true,
    this.delay = Duration.zero,
  });

  @override
  State<LazyVisibility> createState() => _LazyVisibilityState();
}

class _LazyVisibilityState extends State<LazyVisibility> {
  bool _isVisible = false;
  bool _hasBeenVisible = false;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _checkVisibility();
      });
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _checkVisibility();
      });
    }
  }

  void _checkVisibility() {
    // In a real implementation, you'd use a visibility detector package
    // For now, we'll just show after the delay
    if (mounted) {
      setState(() {
        _isVisible = true;
        _hasBeenVisible = true;
      });
      widget.onVisible?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shouldShow = widget.loadOnce ? _hasBeenVisible : _isVisible;

    if (!shouldShow) {
      return widget.placeholder ?? const SizedBox.shrink();
    }

    return widget.child;
  }
}

/// Preloader for prefetching data
class DataPreloader {
  final Map<String, Future<dynamic>> _preloading = {};
  final Map<String, dynamic> _preloaded = {};

  /// Start preloading data
  void preload<T>(String key, Future<T> Function() loader) {
    if (_preloaded.containsKey(key) || _preloading.containsKey(key)) {
      return;
    }

    _preloading[key] = loader().then((value) {
      _preloaded[key] = value;
      _preloading.remove(key);
      return value;
    });
  }

  /// Get preloaded data (or load if not preloaded)
  Future<T> get<T>(String key, Future<T> Function() loader) async {
    if (_preloaded.containsKey(key)) {
      return _preloaded[key] as T;
    }

    if (_preloading.containsKey(key)) {
      return await _preloading[key] as T;
    }

    final value = await loader();
    _preloaded[key] = value;
    return value;
  }

  /// Check if data is preloaded
  bool isPreloaded(String key) => _preloaded.containsKey(key);

  /// Clear preloaded data
  void clear([String? key]) {
    if (key != null) {
      _preloaded.remove(key);
      _preloading.remove(key);
    } else {
      _preloaded.clear();
      _preloading.clear();
    }
  }
}
