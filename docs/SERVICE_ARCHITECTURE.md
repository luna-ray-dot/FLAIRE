# FLAIRE Service Architecture Documentation

## Overview

FLAIRE uses a sophisticated service architecture with lazy loading, dependency injection, and comprehensive provider management. This document outlines the service connections, architecture patterns, and best practices.

## Architecture Components

### 1. Service Registry

The `ServiceRegistry` is the central hub for all service management, providing:

- **Lazy Loading**: Services are created only when first accessed
- **Dependency Injection**: Automatic resolution of service dependencies
- **Service Discovery**: Easy lookup and organization of services
- **Performance Monitoring**: Tracking of service creation and access

```dart
// Service registration
ServiceRegistry().register<MyService>(
  factory: (_) => MyService(),
  dependencies: [DependencyService],
  lazy: true,
);

// Service retrieval
final service = ServiceRegistry().get<MyService>();
```

### 2. Provider Architecture

The app uses a multi-layered provider architecture:

#### Core Providers (Immediate Initialization)
- `AuthProvider`: User authentication and session management
- `UserProvider`: User profile and preferences
- `ThemeProvider`: App theming and appearance
- `GradientThemeProvider`: Dynamic gradient themes

#### Feature Providers (Lazy Loaded)
- `StudyProvider`: Study sessions and flashcard management
- `ExamProvider`: Exam creation, taking, and grading
- `BattleProvider`: Competitive learning battles
- `GroupProvider`: Social learning groups
- `AnalyticsProvider`: Performance tracking and insights

#### AI Providers (Lazy Loaded)
- `AIService`: Core AI functionality
- `AdvancedAIService`: Advanced AI features
- `AIRouter`: Multi-AI backend routing
- `AITutorProvider`: AI tutoring system

#### Integration Providers (Lazy Loaded)
- `SoundService`: Audio and sound effects
- `AccessibilityService`: Accessibility features
- `MultilingualService`: Multi-language support
- `OfflineModeService`: Offline functionality

## Service Categories

### Core Services
Essential services that are initialized immediately:

| Service | Description | Dependencies |
|---------|-------------|--------------|
| `AuthService` | Authentication and user management | None |
| `DatabaseService` | Firestore database operations | None |
| `IntegrationService` | Central service integration hub | ChatGPTServiceV2, DatabaseService, PDFProcessingService |
| `ChatGPTServiceV2` | OpenAI API integration | None |
| `PDFProcessingService` | PDF document processing | None |

### Feature Services
Feature-specific services loaded on demand:

| Service | Description | Dependencies |
|---------|-------------|--------------|
| `StudyService` | Study session management | IntegrationService |
| `ExamService` | Exam system | IntegrationService |
| `BattleService` | Competitive battles | None |
| `GroupService` | Social groups | None |
| `AnalyticsService` | Performance analytics | IntegrationService |

### AI Services
AI-powered services with intelligent routing:

| Service | Description | Dependencies |
|---------|-------------|--------------|
| `AIService` | Core AI functionality | None |
| `AdvancedAIService` | Advanced AI features | None |
| `AIRouter` | Multi-AI backend routing | OpenAI, Gemini, Claude backends |
| `StreamingAIService` | Real-time AI streaming | None |

### Integration Services
Third-party and system integrations:

| Service | Description | Dependencies |
|---------|-------------|--------------|
| `SoundService` | Audio and sound effects | None |
| `AccessibilityService` | Accessibility features | None |
| `MultilingualService` | Multi-language support | None |
| `OfflineModeService` | Offline functionality | None |
| `MobileFirstService` | Mobile-optimized features | None |

## Service Connection Patterns

### 1. Direct Service Access
```dart
// Direct service access through registry
final service = ServiceRegistry().get<MyService>();
```

### 2. Provider-Based Access
```dart
// Access through provider in widget
Consumer<MyProvider>(
  builder: (context, provider, child) {
    return Text(provider.data);
  },
)
```

### 3. Context-Based Access
```dart
// Access through context
final service = context.read<MyService>();
final provider = context.watch<MyProvider>();
```

### 4. Lazy Loading Pattern
```dart
// Lazy provider that creates service only when accessed
LazyProvider<MyService>(
  factory: (_) => ServiceRegistry().get<MyService>(),
)
```

## Navigation and Routing

### Route Structure
All features are accessible through the `AppRouter` with 112+ defined routes:

```dart
// Main navigation routes
static const String dashboardRoute = '/dashboard';
static const String studyRoute = '/study';
static const String examsRoute = '/exams';
static const String battleRoute = '/battle';
static const String groupsRoute = '/groups';

// Feature-specific routes
static const String aiTutorRoute = '/ai-tutor';
static const String analyticsRoute = '/analytics';
static const String settingsRoute = '/settings';
```

### Screen-Provider Mapping
Each screen is connected to its corresponding providers:

| Screen Category | Providers | Services |
|----------------|-----------|----------|
| Study Screens | StudyProvider, FlashcardsProvider | StudyService, IntegrationService |
| Battle Screens | BattleProvider, EnhancedBattleProvider | BattleService, EnhancedBattleService |
| AI Screens | AITutorProvider, ChatProvider | AIService, ChatGPTServiceV2 |
| Social Screens | GroupProvider, SocialProvider | GroupService, SocialService |
| Analytics Screens | AnalyticsProvider | AnalyticsService, PerformanceService |

## Performance Optimizations

### 1. Lazy Loading
- Services are created only when first accessed
- Reduces app startup time
- Improves memory usage

### 2. Dependency Injection
- Automatic resolution of service dependencies
- Prevents circular dependencies
- Enables easy testing and mocking

### 3. Service Caching
- Services are cached after creation
- Prevents duplicate service instances
- Improves performance for repeated access

### 4. Feature-Based Loading
- Providers are loaded by feature category
- Enables feature-specific initialization
- Supports modular architecture

## Testing Strategy

### 1. Unit Tests
- Individual service testing
- Provider behavior testing
- Mock service integration

### 2. Integration Tests
- Service-provider connection testing
- End-to-end feature testing
- Performance testing

### 3. Widget Tests
- Provider integration testing
- UI component testing
- Navigation testing

## Best Practices

### 1. Service Registration
```dart
// Register services with proper dependencies
ServiceRegistry().register<MyService>(
  factory: (deps) => MyService(deps.first as DependencyService),
  dependencies: [DependencyService],
  lazy: true,
);
```

### 2. Provider Usage
```dart
// Use appropriate provider type
LazyChangeNotifierProvider<MyProvider>(
  factory: (_) => MyProvider(
    service: ServiceRegistry().get<MyService>(),
  ),
)
```

### 3. Error Handling
```dart
// Handle service creation errors
try {
  final service = ServiceRegistry().get<MyService>();
} catch (e) {
  // Handle error appropriately
}
```

### 4. Performance Monitoring
```dart
// Monitor service performance
final creationTime = LazyLoadingMonitor.getCreationTime<MyService>();
final accessCount = LazyLoadingMonitor.getAccessCount<MyService>();
```

## Troubleshooting

### Common Issues

1. **Service Not Registered**
   - Check if service is registered in ServiceRegistry
   - Verify service registration in app initialization

2. **Circular Dependencies**
   - Review service dependency chain
   - Use dependency injection properly

3. **Performance Issues**
   - Check lazy loading configuration
   - Monitor service creation times
   - Optimize service dependencies

4. **Provider Not Found**
   - Verify provider is registered in MultiProvider
   - Check provider initialization order

### Debug Tools

1. **Service Registry Debug**
   ```dart
   // List all registered services
   final services = ServiceRegistry().registeredServices;
   print('Registered services: $services');
   ```

2. **Provider Debug**
   ```dart
   // Check provider initialization
   final status = ProviderInitializationManager.getInitializationStatus();
   print('Provider status: $status');
   ```

3. **Performance Monitoring**
   ```dart
   // Monitor lazy loading performance
   final durations = LazyLoadingMonitor.getCreationDurations();
   print('Service creation times: $durations');
   ```

## Future Enhancements

1. **Service Versioning**: Support for service versioning and migration
2. **Service Health Checks**: Automatic service health monitoring
3. **Service Metrics**: Detailed service performance metrics
4. **Service Discovery**: Dynamic service discovery and registration
5. **Service Clustering**: Support for service clustering and load balancing

## Conclusion

The FLAIRE service architecture provides a robust, scalable, and maintainable foundation for the AI-powered learning platform. With lazy loading, dependency injection, and comprehensive provider management, the architecture supports the full range of features while maintaining excellent performance and developer experience.
