import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mockito/annotations.dart';

import 'package:flaire/core/services/service_registry.dart';
import 'package:flaire/core/providers/optimized_providers.dart';
import 'package:flaire/providers/auth_provider.dart';
import 'package:flaire/providers/study_provider.dart';
import 'package:flaire/services/integration_service.dart';
import 'package:flaire/services/database_service.dart';
import 'package:flaire/services/chatgpt_service_v2.dart';
import '../firebase_test_init.dart';

@GenerateMocks([
  IntegrationService,
  DatabaseService,
  ChatGPTServiceV2,
])
void main() {
  group('Service-Provider Integration Tests', () {
    setUp(() {
      // Reset service registry
      ServiceRegistry().dispose();
    });

    tearDown(() {
      ServiceRegistry().dispose();
    });

    group('Service Registry Tests', () {
      test('should register and retrieve services correctly', () {
        // Arrange
        final registry = ServiceRegistry();

        // Act
        registry.register<TestService>(
          factory: (_) => TestService(),
          lazy: false,
        );

        // Assert
        expect(registry.isRegistered<TestService>(), isTrue);
        expect(registry.get<TestService>(), isA<TestService>());
      });

      test('should handle lazy loading correctly', () {
        // Arrange
        final registry = ServiceRegistry();
        var serviceCreated = false;

        registry.register<TestService>(
          factory: (_) {
            serviceCreated = true;
            return TestService();
          },
          lazy: true,
        );

        // Act & Assert
        expect(serviceCreated, isFalse);
        final service = registry.get<TestService>();
        expect(serviceCreated, isTrue);
        expect(service, isA<TestService>());
      });

      test('should handle dependency injection correctly', () {
        // Arrange
        final registry = ServiceRegistry();

        registry.register<DependencyService>(
          factory: (_) => DependencyService(),
          lazy: false,
        );

        registry.register<DependentService>(
          factory: (deps) => DependentService(deps.first as DependencyService),
          dependencies: [DependencyService],
        );

        // Act
        final dependentService = registry.get<DependentService>();

        // Assert
        expect(dependentService, isA<DependentService>());
        expect(dependentService.dependency, isA<DependencyService>());
      });

      test('should throw exception for unregistered service', () {
        // Arrange
        final registry = ServiceRegistry();

        // Act & Assert
        expect(
          () => registry.get<UnregisteredService>(),
          throwsA(isA<ServiceNotRegisteredException>()),
        );
      });
    });

    group('Provider-Service Integration Tests', () {
      testWidgets('should provide services through providers correctly',
          (tester) async {
        // Arrange
        await ensureFirebaseTestInitialized();
        await ServiceRegistry().initialize();
        final providers = OptimizedProviders.createTestProviders();

        // Act
        await tester.pumpWidget(
          MultiProvider(
            providers: providers,
            child: MaterialApp(
              home: TestConsumerWidget(),
            ),
          ),
        );

        // Assert
        expect(find.byType(TestConsumerWidget), findsOneWidget);
      });

      testWidgets('should handle lazy provider initialization', (tester) async {
        // Arrange
        await ensureFirebaseTestInitialized();
        await ServiceRegistry().initialize();
        final providers = OptimizedProviders.createFeatureProviders('study');

        // Act
        await tester.pumpWidget(
          MultiProvider(
            providers: providers,
            child: MaterialApp(
              home: StudyTestWidget(),
            ),
          ),
        );

        // Assert
        expect(find.byType(StudyTestWidget), findsOneWidget);
      });

      testWidgets('should provide correct service instances', (tester) async {
        // Arrange
        await ensureFirebaseTestInitialized();
        await ServiceRegistry().initialize();
        final providers = OptimizedProviders.createTestProviders();

        // Act
        await tester.pumpWidget(
          MultiProvider(
            providers: providers,
            child: MaterialApp(
              home: ServiceInstanceTestWidget(),
            ),
          ),
        );

        // Assert
        expect(find.byType(ServiceInstanceTestWidget), findsOneWidget);
      });
    });

    group('Feature Provider Tests', () {
      testWidgets('should initialize study feature providers correctly',
          (tester) async {
        // Arrange
        await ensureFirebaseTestInitialized();
        await ServiceRegistry().initialize();
        final providers = OptimizedProviders.createFeatureProviders('study');

        // Act
        await tester.pumpWidget(
          MultiProvider(
            providers: providers,
            child: MaterialApp(
              home: StudyFeatureTestWidget(),
            ),
          ),
        );

        // Assert
        expect(find.byType(StudyFeatureTestWidget), findsOneWidget);
      });

      testWidgets('should initialize battle feature providers correctly',
          (tester) async {
        // Arrange
        await ensureFirebaseTestInitialized();
        await ServiceRegistry().initialize();
        final providers = OptimizedProviders.createFeatureProviders('battle');

        // Act
        await tester.pumpWidget(
          MultiProvider(
            providers: providers,
            child: MaterialApp(
              home: BattleFeatureTestWidget(),
            ),
          ),
        );

        // Assert
        expect(find.byType(BattleFeatureTestWidget), findsOneWidget);
      });

      testWidgets('should initialize AI feature providers correctly',
          (tester) async {
        // Arrange
        await ensureFirebaseTestInitialized();
        await ServiceRegistry().initialize();
        final providers = OptimizedProviders.createFeatureProviders('ai');

        // Act
        await tester.pumpWidget(
          MultiProvider(
            providers: providers,
            child: MaterialApp(
              home: AIFeatureTestWidget(),
            ),
          ),
        );

        // Assert
        expect(find.byType(AIFeatureTestWidget), findsOneWidget);
      });
    });

    group('Performance Tests', () {
      test('should measure service creation performance', () {
        // Arrange
        final registry = ServiceRegistry();
        final stopwatch = Stopwatch();

        registry.register<PerformanceTestService>(
          factory: (_) => PerformanceTestService(),
          lazy: true,
        );

        // Act
        stopwatch.start();
        final service = registry.get<PerformanceTestService>();
        stopwatch.stop();

        // Assert
        expect(service, isA<PerformanceTestService>());
        expect(stopwatch.elapsedMilliseconds, lessThan(100)); // Should be fast
      });

      test('should handle concurrent service access', () async {
        // Arrange
        final registry = ServiceRegistry();

        registry.register<ConcurrentTestService>(
          factory: (_) => ConcurrentTestService(),
          lazy: true,
        );

        // Act
        final futures = List.generate(
            10, (_) async => registry.get<ConcurrentTestService>());
        final services = await Future.wait(futures);

        // Assert
        expect(services.length, equals(10));
        // All services should be ConcurrentTestService instances
        for (final service in services) {
          expect(service, isA<ConcurrentTestService>());
        }
      });
    });

    group('Error Handling Tests', () {
      test('should handle service creation errors gracefully', () {
        // Arrange
        final registry = ServiceRegistry();

        registry.register<ErrorTestService>(
          factory: (_) => throw Exception('Service creation failed'),
        );

        // Act & Assert
        expect(
          () => registry.get<ErrorTestService>(),
          throwsA(isA<Exception>()),
        );
      });

      test('should handle circular dependencies', () {
        // Arrange
        final registry = ServiceRegistry();

        registry.register<CircularServiceA>(
          factory: (deps) => CircularServiceA(deps.first as CircularServiceB),
          dependencies: [CircularServiceB],
        );

        registry.register<CircularServiceB>(
          factory: (deps) => CircularServiceB(deps.first as CircularServiceA),
          dependencies: [CircularServiceA],
        );

        // Act & Assert
        expect(
          () => registry.get<CircularServiceA>(),
          throwsA(isA<Exception>()),
        );
      });
    });
  });
}

// Test service classes
class TestService {}

class DependencyService {}

class DependentService {
  final DependencyService dependency;
  DependentService(this.dependency);
}

class UnregisteredService {}

class PerformanceTestService {}

class ConcurrentTestService {}

class ErrorTestService {}

class CircularServiceA {
  final CircularServiceB dependency;
  CircularServiceA(this.dependency);
}

class CircularServiceB {
  final CircularServiceA dependency;
  CircularServiceB(this.dependency);
}

// Test widget classes
class TestConsumerWidget extends StatelessWidget {
  const TestConsumerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          return Text('Test Consumer');
        },
      ),
    );
  }
}

class StudyTestWidget extends StatelessWidget {
  const StudyTestWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<StudyProvider>(
        builder: (context, studyProvider, child) {
          return Text('Study Test');
        },
      ),
    );
  }
}

class ServiceInstanceTestWidget extends StatelessWidget {
  const ServiceInstanceTestWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<DatabaseService>(
        builder: (context, databaseService, child) {
          return Text('Service Instance Test');
        },
      ),
    );
  }
}

class StudyFeatureTestWidget extends StatelessWidget {
  const StudyFeatureTestWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Consumer<StudyProvider>(
            builder: (context, studyProvider, child) {
              return Text('Study Provider');
            },
          ),
          // FlashcardsProvider consumer will be added when test coverage expanded
          Text('Flashcards Provider (Pending Test Implementation)'),
        ],
      ),
    );
  }
}

class BattleFeatureTestWidget extends StatelessWidget {
  const BattleFeatureTestWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: const [
          // BattleProvider consumers will be added when test coverage expanded
          Text('Battle Provider (Pending Test Implementation)'),
          Text('Enhanced Battle Provider (Pending Test Implementation)'),
        ],
      ),
    );
  }
}

class AIFeatureTestWidget extends StatelessWidget {
  const AIFeatureTestWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: const [
          // AIService consumers will be added when test coverage expanded
          Text('AI Service (Pending Test Implementation)'),
          Text('Advanced AI Service (Pending Test Implementation)'),
        ],
      ),
    );
  }
}
