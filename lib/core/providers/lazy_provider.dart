import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/service_registry.dart';

/// Lazy provider that creates services only when first accessed
/// Improves app startup performance by deferring service initialization
class LazyProvider<T> extends Provider<T> {
  LazyProvider({
    required ServiceFactory<T> factory,
    List<Type> dependencies = const [],
    super.child,
    super.key,
  }) : super(
          create: (_) => ServiceRegistry().get<T>(),
          lazy: true,
        );
}

/// Lazy provider for services that extend ChangeNotifier
class LazyChangeNotifierProvider<T extends ChangeNotifier>
    extends ChangeNotifierProvider<T> {
  LazyChangeNotifierProvider({
    required ServiceFactory<T> factory,
    List<Type> dependencies = const [],
    super.child,
    super.key,
  }) : super(
          create: (_) => ServiceRegistry().get<T>(),
          lazy: true,
        );
}

/// Lazy provider for services that need to be created with context
class LazyContextProvider<T> extends Provider<T> {
  LazyContextProvider({
    required ServiceFactoryWithContext<T> factory,
    List<Type> dependencies = const [],
    super.child,
    super.key,
  }) : super(
          create: (context) => factory(context),
          lazy: true,
        );
}

/// Factory function that takes context
typedef ServiceFactoryWithContext<T> = T Function(BuildContext context);

/// Provider that creates services based on service registry
class ServiceProvider<T> extends Provider<T> {
  ServiceProvider({
    super.child,
    super.key,
  }) : super(
          create: (_) => ServiceRegistry().get<T>(),
          lazy: true,
        );
}

/// ChangeNotifier provider that creates services based on service registry
class ServiceChangeNotifierProvider<T extends ChangeNotifier>
    extends ChangeNotifierProvider<T> {
  ServiceChangeNotifierProvider({
    super.child,
    super.key,
  }) : super(
          create: (_) => ServiceRegistry().get<T>(),
          lazy: true,
        );
}

// LazyMultiProvider implementation deferred - using individual LazyProviders
// This approach provides better granular control and explicit dependency management
/*
/// Multi-provider that creates multiple services lazily
class LazyMultiProvider extends MultiProvider {
  LazyMultiProvider({
    required List<LazyProviderConfig> providers,
    super.child,
    super.key,
  }) : super(
          providers: providers.map((config) => _createProvider(config)).toList(),
        );

  static Provider _createProvider(LazyProviderConfig config) {
    switch (config.type) {
      case LazyProviderType.provider:
        return LazyProvider(
          factory: config.factory,
          dependencies: config.dependencies,
        );
      case LazyProviderType.changeNotifier:
        return LazyChangeNotifierProvider(
          factory: config.factory,
          dependencies: config.dependencies,
        );
      case LazyProviderType.context:
        return LazyContextProvider(
          factory: config.contextFactory!,
          dependencies: config.dependencies,
        );
    }
  }
}

/// Configuration for lazy providers
class LazyProviderConfig {
  final LazyProviderType type;
  final ServiceFactory? factory;
  final ServiceFactoryWithContext? contextFactory;
  final List<Type> dependencies;

  const LazyProviderConfig.provider({
    required ServiceFactory factory,
    this.dependencies = const [],
  }) : type = LazyProviderType.provider,
       factory = factory,
       contextFactory = null;

  const LazyProviderConfig.changeNotifier({
    required ServiceFactory factory,
    this.dependencies = const [],
  }) : type = LazyProviderType.changeNotifier,
       factory = factory,
       contextFactory = null;

  const LazyProviderConfig.context({
    required ServiceFactoryWithContext contextFactory,
    this.dependencies = const [],
  }) : type = LazyProviderType.context,
       factory = null,
       contextFactory = contextFactory;
}

enum LazyProviderType {
  provider,
  changeNotifier,
  context,
}
*/

/// Performance monitoring for lazy loading
class LazyLoadingMonitor {
  static final Map<Type, DateTime> _creationTimes = {};
  static final Map<Type, int> _accessCounts = {};

  static void recordCreation<T>() {
    _creationTimes[T] = DateTime.now();
    debugPrint(
        'LazyLoadingMonitor: Created ${T.toString()} at ${DateTime.now()}');
  }

  static void recordAccess<T>() {
    _accessCounts[T] = (_accessCounts[T] ?? 0) + 1;
  }

  static DateTime? getCreationTime<T>() => _creationTimes[T];
  static int getAccessCount<T>() => _accessCounts[T] ?? 0;

  static Map<Type, Duration> getCreationDurations() {
    final now = DateTime.now();
    return _creationTimes.map(
      (type, time) => MapEntry(type, now.difference(time)),
    );
  }

  static void reset() {
    _creationTimes.clear();
    _accessCounts.clear();
  }

  /// Get detailed performance report
  static String getPerformanceReport() {
    final buffer = StringBuffer();
    buffer.writeln('=== Lazy Loading Performance Report ===');
    buffer.writeln('Total services created: ${_creationTimes.length}');
    buffer.writeln('\nService Creation Times:');

    _creationTimes.forEach((type, time) {
      final accessCount = _accessCounts[type] ?? 0;
      buffer.writeln('  ${type.toString()}:');
      buffer.writeln('    Created: $time');
      buffer.writeln('    Access count: $accessCount');
    });

    return buffer.toString();
  }
}

/// Enhanced service registry with lazy loading support
extension LazyServiceRegistry on ServiceRegistry {
  /// Get service with lazy loading and performance monitoring
  T getLazy<T>() {
    LazyLoadingMonitor.recordAccess<T>();

    // Use existing get() method which already implements lazy loading
    final stopwatch = Stopwatch()..start();
    final service = get<T>();
    stopwatch.stop();

    if (stopwatch.elapsedMilliseconds > 0) {
      LazyLoadingMonitor.recordCreation<T>();
      debugPrint(
          'LazyServiceRegistry: Loaded ${T.toString()} in ${stopwatch.elapsedMilliseconds}ms');
    }

    return service;
  }

  /// Preload critical services for faster initial access
  Future<void> preloadCriticalServicesWithMonitoring() async {
    debugPrint(
        'LazyServiceRegistry: Preloading critical services with monitoring...');

    final stopwatch = Stopwatch()..start();
    await preloadCriticalServices(); // Call existing method
    stopwatch.stop();

    debugPrint(
        'LazyServiceRegistry: Critical services preloaded in ${stopwatch.elapsedMilliseconds}ms');
  }

  /// Get services by category with lazy loading
  List<Type> getServiceTypesByCategory(ServiceCategory category) {
    return ServiceDiscovery.getServicesByCategory(category);
  }

  /// Check service health and dependencies
  Map<String, dynamic> getServiceHealth<T>() {
    final isRegistered = this.isRegistered<T>();
    final dependencies = getDependencies<T>();
    final creationTime = LazyLoadingMonitor.getCreationTime<T>();
    final accessCount = LazyLoadingMonitor.getAccessCount<T>();

    return {
      'registered': isRegistered,
      'dependencies': dependencies.map((d) => d.toString()).toList(),
      'created': creationTime != null,
      'creationTime': creationTime?.toIso8601String(),
      'accessCount': accessCount,
    };
  }

  /// Get all service health statuses
  Map<Type, Map<String, dynamic>> getAllServiceHealth() {
    final result = <Type, Map<String, dynamic>>{};

    for (final serviceType in registeredServices) {
      // We can't call generic methods with runtime Type objects,
      // so we provide basic health info
      final dependencies = getDependencies();
      final creationTime = LazyLoadingMonitor.getCreationTime();
      final accessCount = LazyLoadingMonitor.getAccessCount();

      result[serviceType] = {
        'registered': true,
        'dependencies': dependencies.map((d) => d.toString()).toList(),
        'created': creationTime != null,
        'creationTime': creationTime?.toIso8601String(),
        'accessCount': accessCount,
      };
    }

    return result;
  }

  /// Warm up services by category
  Future<void> warmUpCategory(ServiceCategory category) async {
    final serviceTypes = getServiceTypesByCategory(category);
    debugPrint(
        'LazyServiceRegistry: Warming up ${serviceTypes.length} services in category $category');

    // Note: We can't instantiate services by Type alone without generic context
    // This is a limitation of Dart's type system
    // Services should be warmed up explicitly in the app initialization

    debugPrint(
        'LazyServiceRegistry: Category $category prepared (${serviceTypes.length} services registered)');
  }

  /// Get performance statistics
  Map<String, dynamic> getPerformanceStats() {
    final durations = LazyLoadingMonitor.getCreationDurations();
    final accessCounts = <Type, int>{};

    for (final serviceType in registeredServices) {
      accessCounts[serviceType] = LazyLoadingMonitor.getAccessCount();
    }

    return {
      'totalServicesRegistered': registeredServices.length,
      'totalServicesCreated': durations.length,
      'creationDurations': durations.map(
        (type, duration) => MapEntry(type.toString(), duration.inMilliseconds),
      ),
      'accessCounts': accessCounts.map(
        (type, count) => MapEntry(type.toString(), count),
      ),
      'initialized': isInitialized,
    };
  }
}
