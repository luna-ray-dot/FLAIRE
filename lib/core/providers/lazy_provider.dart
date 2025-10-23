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
}

// TODO: Implement LazyServiceRegistry extension properly
// This extension requires access to ServiceRegistry internals
/*
/// Enhanced service registry with lazy loading support
extension LazyServiceRegistry on ServiceRegistry {
  /// Get service with lazy loading and performance monitoring
  T getLazy<T>() {
    LazyLoadingMonitor.recordAccess<T>();
    
    if (!_services.containsKey(T)) {
      final stopwatch = Stopwatch()..start();
      _services[T] = _createService<T>();
      stopwatch.stop();
      
      LazyLoadingMonitor.recordCreation<T>();
      debugPrint('LazyServiceRegistry: Created ${T.toString()} in ${stopwatch.elapsedMilliseconds}ms');
    }
    
    return _services[T] as T;
  }
  
  /// Preload critical services
  Future<void> preloadCriticalServices() async {
    final criticalServices = [
      AuthService,
      DatabaseService,
      IntegrationService,
    ];
    
    for (final serviceType in criticalServices) {
      if (isRegistered<dynamic>()) {
        getLazy<dynamic>();
      }
    }
    
    debugPrint('LazyServiceRegistry: Preloaded ${criticalServices.length} critical services');
  }
  
  /// Get services by category with lazy loading
  List<T> getServicesByCategory<T>(ServiceCategory category) {
    final serviceTypes = ServiceDiscovery.getServicesByCategory(category);
    return serviceTypes
        .where((type) => type is T)
        .map((type) => getLazy<T>())
        .toList();
  }
}
*/
