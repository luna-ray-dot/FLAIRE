/// Enterprise-grade Service Locator / Dependency Injection
///
/// Provides loose coupling between services using GetIt pattern.
/// Benefits:
/// - Easy to swap implementations for testing
/// - Singleton management for expensive services
/// - Lazy initialization for better startup performance
/// - Clear dependency graph
///
/// Part of the architecture improvements addressing:
/// 🟠 Tight coupling between services
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_storage/firebase_storage.dart';
import '../../utils/logger.dart';

// Import services
import '../auth_service.dart';
import '../ai/resilient_ai_service.dart';
import '../offline/offline_storage_service.dart';
import '../flashcards_service.dart';
import '../spaced_repetition_service.dart';
import '../document_service.dart';
import '../notifications/notification_service.dart';

/// Service Locator singleton for dependency injection
class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();
  factory ServiceLocator() => _instance;
  ServiceLocator._internal();

  final Map<Type, dynamic> _services = {};
  final Map<Type, dynamic Function()> _factories = {};
  final Map<Type, bool> _singletons = {};
  bool _initialized = false;

  /// Check if service locator is initialized
  bool get isInitialized => _initialized;

  /// Initialize all services
  /// Call this once at app startup (in main.dart)
  Future<void> initialize() async {
    if (_initialized) {
      Logger.warning('ServiceLocator already initialized');
      return;
    }

    Logger.info('Initializing ServiceLocator...');

    // Register Firebase instances (always singletons)
    registerSingleton<FirebaseFirestore>(FirebaseFirestore.instance);
    registerSingleton<fb_auth.FirebaseAuth>(fb_auth.FirebaseAuth.instance);
    registerSingleton<FirebaseStorage>(FirebaseStorage.instance);

    // Register core services as singletons
    registerLazySingleton<AuthService>(() => AuthService());
    registerSingleton<ResilientAIService>(ResilientAIService.instance);
    registerLazySingleton<OfflineStorageService>(() => OfflineStorageService());
    registerLazySingleton<NotificationService>(() => NotificationService());

    // Register domain services
    registerLazySingleton<FlashcardsService>(() => FlashcardsService());
    registerLazySingleton<SpacedRepetitionService>(
        () => SpacedRepetitionService());
    // Note: DocumentService requires ChatGPTServiceV2, register when needed
    // registerLazySingleton<DocumentService>(() => DocumentService(chatGPTService: ...));

    // Initialize offline storage
    final offlineStorage = get<OfflineStorageService>();
    await offlineStorage.initialize();

    _initialized = true;
    Logger.info(
        'ServiceLocator initialized with ${_services.length + _factories.length} services');
  }

  /// Register a singleton instance (already created)
  void registerSingleton<T>(T instance) {
    _services[T] = instance;
    _singletons[T] = true;
    Logger.debug('Registered singleton: $T');
  }

  /// Register a lazy singleton (created on first access)
  void registerLazySingleton<T>(T Function() factory) {
    _factories[T] = factory;
    _singletons[T] = true;
    Logger.debug('Registered lazy singleton: $T');
  }

  /// Register a factory (new instance each time)
  void registerFactory<T>(T Function() factory) {
    _factories[T] = factory;
    _singletons[T] = false;
    Logger.debug('Registered factory: $T');
  }

  /// Get a service instance
  T get<T>() {
    // Check if already instantiated
    if (_services.containsKey(T)) {
      return _services[T] as T;
    }

    // Check if we have a factory
    if (_factories.containsKey(T)) {
      final instance = _factories[T]!() as T;

      // If singleton, store it
      if (_singletons[T] == true) {
        _services[T] = instance;
      }

      return instance;
    }

    throw ServiceNotFoundError(
        'Service $T not registered. Did you call ServiceLocator().initialize()?');
  }

  /// Get a service instance or null if not found
  T? tryGet<T>() {
    try {
      return get<T>();
    } catch (_) {
      return null;
    }
  }

  /// Check if a service is registered
  bool isRegistered<T>() {
    return _services.containsKey(T) || _factories.containsKey(T);
  }

  /// Unregister a service (useful for testing)
  void unregister<T>() {
    _services.remove(T);
    _factories.remove(T);
    _singletons.remove(T);
  }

  /// Reset all services (useful for testing)
  void reset() {
    _services.clear();
    _factories.clear();
    _singletons.clear();
    _initialized = false;
    Logger.info('ServiceLocator reset');
  }

  /// Dispose all disposable services
  Future<void> dispose() async {
    for (final service in _services.values) {
      if (service is Disposable) {
        await service.dispose();
      }
    }
    reset();
  }
}

/// Error thrown when service is not found
class ServiceNotFoundError extends Error {
  final String message;
  ServiceNotFoundError(this.message);

  @override
  String toString() => 'ServiceNotFoundError: $message';
}

/// Interface for disposable services
abstract class Disposable {
  Future<void> dispose();
}

// ============================================================
// CONVENIENCE EXTENSIONS
// ============================================================

/// Global accessor for common services
/// Usage: sl<AuthService>()
T sl<T>() => ServiceLocator().get<T>();

/// Extension to get services from context
extension ServiceLocatorExtension on ServiceLocator {
  // Convenience getters for common services
  AuthService get auth => get<AuthService>();
  ResilientAIService get ai => get<ResilientAIService>();
  OfflineStorageService get offline => get<OfflineStorageService>();
  FlashcardsService get flashcards => get<FlashcardsService>();
  SpacedRepetitionService get spacedRepetition =>
      get<SpacedRepetitionService>();
  DocumentService get documents => get<DocumentService>();
  NotificationService get notifications => get<NotificationService>();

  // Firebase instances
  FirebaseFirestore get firestore => get<FirebaseFirestore>();
  fb_auth.FirebaseAuth get firebaseAuth => get<fb_auth.FirebaseAuth>();
  FirebaseStorage get storage => get<FirebaseStorage>();
}

// ============================================================
// SERVICE INTERFACES (for testing/mocking)
// ============================================================

/// Interface for AI service operations
abstract class IAIService {
  Future<String> chat(String message, {String? systemPrompt});
  Future<String> generateContent(String prompt);
}

/// Interface for offline storage operations
abstract class IOfflineStorage {
  Future<void> initialize();
  bool get isOnline;
  Future<void> forcSync();
}

/// Interface for authentication operations
abstract class IAuthService {
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  bool get isAuthenticated;
}
