# Flaire Testing Guide

This document provides comprehensive information about testing the Flaire AI Study Platform.

## Overview

Flaire uses a comprehensive testing strategy that includes:
- **Unit Tests**: Test individual functions and methods
- **Widget Tests**: Test UI components and interactions
- **Integration Tests**: Test complete user flows
- **Service Tests**: Test backend services and APIs
- **Performance Tests**: Test app performance and responsiveness
- **Security Tests**: Test security vulnerabilities and data protection

## Test Structure

```
test/
├── unit/                    # Unit tests for individual functions
├── widgets/                 # Widget tests for UI components
├── integration/             # Integration tests for user flows
├── services/                # Service tests for backend logic
├── screens/                 # Screen tests for complete screens
├── performance/             # Performance tests
├── security/                # Security tests
├── test_config.dart         # Test configuration and utilities
├── run_tests.sh            # Test runner script
└── README.md               # Test documentation
```

## Running Tests

### Prerequisites

1. Flutter SDK installed
2. Dart SDK installed
3. Test dependencies installed (`flutter pub get`)

### Basic Test Commands

```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/services/auth_service_test.dart

# Run tests with coverage
flutter test --coverage

# Run tests in watch mode
flutter test --watch
```

### Using the Test Runner Script

```bash
# Make script executable
chmod +x test/run_tests.sh

# Run all tests
./test/run_tests.sh

# Run specific test types
./test/run_tests.sh unit
./test/run_tests.sh widget
./test/run_tests.sh integration
./test/run_tests.sh service
./test/run_tests.sh screen

# Run tests with coverage
./test/run_tests.sh coverage

# Run specific test file
./test/run_tests.sh specific test/services/auth_service_test.dart

# Run tests in watch mode
./test/run_tests.sh watch

# Clean test artifacts
./test/run_tests.sh clean

# Generate test mocks
./test/run_tests.sh mocks

# Show coverage
./test/run_tests.sh show-coverage
```

## Test Types

### Unit Tests

Unit tests test individual functions and methods in isolation.

**Location**: `test/unit/`

**Example**:
```dart
test('should calculate correct score', () {
  // Arrange
  final correctAnswers = 8;
  final totalQuestions = 10;
  
  // Act
  final score = calculateScore(correctAnswers, totalQuestions);
  
  // Assert
  expect(score, equals(80.0));
});
```

**Coverage**: Functions, methods, classes, utilities

### Widget Tests

Widget tests test UI components and user interactions.

**Location**: `test/widgets/`

**Example**:
```dart
testWidgets('should display login form', (WidgetTester tester) async {
  // Arrange
  await tester.pumpWidget(LoginScreen());
  
  // Act
  await tester.pumpAndSettle();
  
  // Assert
  expect(find.text('Sign In'), findsOneWidget);
  expect(find.byType(TextFormField), findsNWidgets(2));
});
```

**Coverage**: UI components, user interactions, form validation

### Integration Tests

Integration tests test complete user flows and app functionality.

**Location**: `test/integration/`

**Example**:
```dart
testWidgets('should complete login flow', (WidgetTester tester) async {
  // Arrange
  await tester.pumpWidget(MyApp());
  
  // Act
  await tester.enterText(find.byType(TextFormField).first, 'test@example.com');
  await tester.enterText(find.byType(TextFormField).last, 'password123');
  await tester.tap(find.text('Sign In'));
  await tester.pumpAndSettle();
  
  // Assert
  expect(find.text('Dashboard'), findsOneWidget);
});
```

**Coverage**: User flows, navigation, complete features

### Service Tests

Service tests test backend services and API integrations.

**Location**: `test/services/`

**Example**:
```dart
test('should authenticate user successfully', () async {
  // Arrange
  when(mockAuth.signIn(any, any)).thenAnswer((_) async => mockUser);
  
  // Act
  final result = await authService.signIn('test@example.com', 'password');
  
  // Assert
  expect(result, isNotNull);
  expect(result.email, equals('test@example.com'));
});
```

**Coverage**: API calls, data processing, business logic

### Screen Tests

Screen tests test complete screens and their functionality.

**Location**: `test/screens/`

**Example**:
```dart
testWidgets('should display dashboard with user data', (WidgetTester tester) async {
  // Arrange
  when(mockUserProvider.user).thenReturn(testUser);
  
  // Act
  await tester.pumpWidget(DashboardScreen());
  await tester.pumpAndSettle();
  
  // Assert
  expect(find.text('Welcome, Test User'), findsOneWidget);
  expect(find.byType(StudyCard), findsNWidgets(3));
});
```

**Coverage**: Complete screens, screen-specific functionality

## Test Configuration

### Test Utilities

The `test_config.dart` file provides utilities for testing:

```dart
// Initialize test environment
await TestConfig.initialize();

// Create mock user
final user = TestConfig.createMockUser(
  uid: 'test-user-123',
  email: 'test@example.com',
);

// Create mock document
final doc = TestConfig.createMockDocumentSnapshot(
  id: 'test-doc-123',
  data: {'title': 'Test Document'},
);
```

### Mock Data

Test data constants are available in `TestConfig`:

```dart
// User data
TestConfig.testUserData

// Document data
TestConfig.testDocumentData

// Flashcard data
TestConfig.testFlashcardData

// Battle data
TestConfig.testBattleData

// Group data
TestConfig.testGroupData

// Message data
TestConfig.testMessageData

// Notification data
TestConfig.testNotificationData
```

## Testing Best Practices

### 1. Test Structure

Follow the AAA pattern:
- **Arrange**: Set up test data and mocks
- **Act**: Execute the code being tested
- **Assert**: Verify the expected outcome

### 2. Test Naming

Use descriptive test names:
```dart
test('should return error when email is invalid', () {
  // Test implementation
});

test('should display loading indicator when signing in', () {
  // Test implementation
});
```

### 3. Test Isolation

Each test should be independent:
```dart
setUp(() {
  // Reset mocks and state before each test
  reset(mockAuth);
  reset(mockUser);
});
```

### 4. Mock Usage

Use mocks for external dependencies:
```dart
@GenerateMocks([FirebaseAuth, User])
void main() {
  late MockFirebaseAuth mockAuth;
  late MockUser mockUser;
  
  setUp(() {
    mockAuth = MockFirebaseAuth();
    mockUser = MockUser();
  });
}
```

### 5. Async Testing

Handle async operations properly:
```dart
test('should load user data asynchronously', () async {
  // Arrange
  when(mockService.loadUser()).thenAnswer((_) async => testUser);
  
  // Act
  final result = await userService.loadUser();
  
  // Assert
  expect(result, equals(testUser));
});
```

### 6. Widget Testing

Test widget interactions:
```dart
testWidgets('should update text when button is pressed', (WidgetTester tester) async {
  // Arrange
  await tester.pumpWidget(MyWidget());
  
  // Act
  await tester.tap(find.byType(ElevatedButton));
  await tester.pumpAndSettle();
  
  // Assert
  expect(find.text('Updated Text'), findsOneWidget);
});
```

## Coverage

### Running Coverage

```bash
# Run tests with coverage
flutter test --coverage

# Generate HTML coverage report
genhtml coverage/lcov.info -o coverage/html
```

### Coverage Goals

- **Unit Tests**: 90%+ coverage
- **Widget Tests**: 80%+ coverage
- **Integration Tests**: 70%+ coverage
- **Service Tests**: 85%+ coverage

### Coverage Reports

Coverage reports are generated in:
- `coverage/lcov.info` - LCOV format
- `coverage/html/` - HTML format (if genhtml is available)

## Performance Testing

### Performance Test Types

1. **Load Testing**: Test app performance under load
2. **Memory Testing**: Test memory usage and leaks
3. **Battery Testing**: Test battery consumption
4. **Network Testing**: Test network performance

### Running Performance Tests

```bash
# Run performance tests
./test/run_tests.sh performance

# Run specific performance test
flutter test test/performance/load_test.dart
```

## Security Testing

### Security Test Types

1. **Authentication Testing**: Test login security
2. **Authorization Testing**: Test access controls
3. **Data Protection Testing**: Test data encryption
4. **Input Validation Testing**: Test input sanitization

### Running Security Tests

```bash
# Run security tests
./test/run_tests.sh security

# Run specific security test
flutter test test/security/auth_security_test.dart
```

## Continuous Integration

### GitHub Actions

Tests are automatically run on:
- Pull requests
- Push to main branch
- Release tags

### Test Matrix

Tests run on:
- Flutter stable
- Flutter beta
- Flutter dev
- Multiple platforms (Android, iOS, Web)

## Troubleshooting

### Common Issues

1. **Test Timeout**: Increase timeout duration
2. **Mock Issues**: Ensure mocks are properly set up
3. **Async Issues**: Use `pumpAndSettle()` for widget tests
4. **Coverage Issues**: Check test file paths

### Debug Tips

1. Use `debugPrint()` for debugging
2. Check test logs for errors
3. Verify mock setup
4. Test one component at a time

## Test Maintenance

### Regular Tasks

1. **Update Tests**: Keep tests in sync with code changes
2. **Review Coverage**: Ensure coverage goals are met
3. **Clean Up**: Remove obsolete tests
4. **Optimize**: Improve test performance

### Test Review

- Review tests during code review
- Ensure tests cover edge cases
- Verify test quality and readability
- Check for test duplication

## Resources

### Documentation

- [Flutter Testing](https://flutter.dev/docs/testing)
- [Widget Testing](https://flutter.dev/docs/cookbook/testing/widget)
- [Integration Testing](https://flutter.dev/docs/testing/integration-tests)

### Tools

- [Mockito](https://pub.dev/packages/mockito) - Mocking framework
- [Flutter Test](https://pub.dev/packages/flutter_test) - Testing framework
- [Integration Test](https://pub.dev/packages/integration_test) - Integration testing

### Best Practices

- [Testing Best Practices](https://flutter.dev/docs/testing/best-practices)
- [Widget Testing Cookbook](https://flutter.dev/docs/cookbook/testing/widget)
- [Integration Testing Cookbook](https://flutter.dev/docs/cookbook/testing/integration)

## Support

For testing questions or issues:

1. Check this documentation
2. Review test examples
3. Check Flutter testing guides
4. Ask in the team chat
5. Create an issue in the repository

## Contributing

When adding new tests:

1. Follow the testing structure
2. Use descriptive test names
3. Include proper documentation
4. Ensure good coverage
5. Test edge cases
6. Keep tests maintainable

