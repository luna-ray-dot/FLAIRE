import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';

import 'package:flaire/core/services/service_registry.dart';
import 'package:flaire/services/integration_service.dart';
import 'package:flaire/services/database_service.dart';
import 'package:flaire/services/chatgpt_service_v2.dart';

import 'test_config.mocks.dart';

/// Test configuration for integration tests
class TestConfig {
  static void setupMocks() {
    // Mock services are configured via @GenerateMocks annotation
    // Services are now fully implemented - tests can use real implementations
    // or extend mocks as needed for specific test scenarios
  }

  static void setupServiceRegistry() {
    // Register test services
    ServiceRegistry().register<IntegrationService>(
      factory: (_) => MockIntegrationService(),
      lazy: false,
    );

    ServiceRegistry().register<DatabaseService>(
      factory: (_) => MockDatabaseService(),
      lazy: false,
    );

    ServiceRegistry().register<ChatGPTServiceV2>(
      factory: (_) => MockChatGPTServiceV2(),
      lazy: false,
    );
  }

  static void tearDown() {
    ServiceRegistry().dispose();
  }
}

/// Test utilities for service testing
class ServiceTestUtils {
  /// Create a test service registry
  static ServiceRegistry createTestRegistry() {
    final registry = ServiceRegistry();
    TestConfig.setupServiceRegistry();
    return registry;
  }

  /// Measure service creation time
  static Duration measureServiceCreation<T>(ServiceRegistry registry) {
    final stopwatch = Stopwatch()..start();
    registry.get<T>();
    stopwatch.stop();
    return stopwatch.elapsed;
  }

  /// Test service dependency resolution
  static void testDependencyResolution<T>(ServiceRegistry registry) {
    expect(() => registry.get<T>(), returnsNormally);
  }

  /// Test service singleton behavior
  static void testSingletonBehavior<T>(ServiceRegistry registry) {
    final service1 = registry.get<T>();
    final service2 = registry.get<T>();
    expect(identical(service1, service2), isTrue);
  }
}

/// Mock service classes for testing
@GenerateMocks([
  IntegrationService,
  DatabaseService,
  ChatGPTServiceV2,
])
class MockServices {}
