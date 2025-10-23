import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Test configuration and utilities for Flaire tests
class TestConfig {
  static bool _isInitialized = false;

  /// Initialize test environment
  static Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize Firebase for testing
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'test-api-key',
        appId: 'test-app-id',
        messagingSenderId: 'test-sender-id',
        projectId: 'test-project-id',
        authDomain: 'test-project-id.firebaseapp.com',
        storageBucket: 'test-project-id.appspot.com',
        measurementId: 'test-measurement-id',
      ),
    );

    _isInitialized = true;
  }

  /// Create mock user for testing
  static MockUser createMockUser({
    String uid = 'test-user-123',
    String email = 'test@example.com',
    String displayName = 'Test User',
    String? photoURL,
    bool emailVerified = true,
  }) {
    final mockUser = MockUser();
    when(mockUser.uid).thenReturn(uid);
    when(mockUser.email).thenReturn(email);
    when(mockUser.displayName).thenReturn(displayName);
    when(mockUser.photoURL).thenReturn(photoURL);
    when(mockUser.emailVerified).thenReturn(emailVerified);
    return mockUser;
  }

  /// Create mock document snapshot
  // Firestore-specific mocks were removed to avoid extending/implementing sealed classes.
  // Prefer using real Firebase emulator or composition-based fakes in tests that need Firestore.

  /// Create mock Firebase Auth
  static FirebaseAuth createMockFirebaseAuth({
    User? currentUser,
  }) {
    final mockAuth = MockFirebaseAuth();
    when(mockAuth.currentUser).thenReturn(currentUser);
    return mockAuth;
  }

  /// Create mock Google Sign In
  static GoogleSignIn createMockGoogleSignIn() {
    return MockGoogleSignIn();
  }

  // Firestore mocking removed; use emulator or wrappers in test code instead.

  /// Test data constants
  static const Map<String, dynamic> testUserData = {
    'uid': 'test-user-123',
    'email': 'test@example.com',
    'displayName': 'Test User',
    'photoURL': null,
    'emailVerified': true,
    'createdAt': '2023-01-01T00:00:00.000Z',
    'lastLoginAt': '2023-01-01T00:00:00.000Z',
    'onboardingCompleted': true,
    'role': 'user',
    'isActive': true,
    'preferences': {
      'theme': 'system',
      'language': 'en',
      'notifications': {
        'email': true,
        'push': true,
        'studyReminders': true,
        'battleInvites': true,
        'groupMessages': true,
      },
    },
    'stats': {
      'totalStudyTime': 0,
      'totalBattles': 0,
      'battlesWon': 0,
      'currentStreak': 0,
      'longestStreak': 0,
      'level': 1,
      'xp': 0,
      'badges': [],
    },
    'learningProfile': {
      'learningStyle': 'visual',
      'difficulty': 'medium',
      'subjects': [],
      'goals': [],
      'timezone': 'UTC',
    },
  };

  static const Map<String, dynamic> testDocumentData = {
    'id': 'test-doc-123',
    'title': 'Test Document',
    'content': 'This is test content for the document.',
    'pages': 10,
    'topics': ['Mathematics', 'Physics'],
    'difficulty': 'intermediate',
    'userId': 'test-user-123',
    'createdAt': '2023-01-01T00:00:00.000Z',
    'updatedAt': '2023-01-01T00:00:00.000Z',
    'isPublic': false,
    'status': 'completed',
  };

  static const Map<String, dynamic> testFlashcardData = {
    'id': 'test-flashcard-123',
    'front': 'What is 2 + 2?',
    'back': '4',
    'difficulty': 'easy',
    'subject': 'Mathematics',
    'tags': ['arithmetic', 'basic'],
    'userId': 'test-user-123',
    'documentId': 'test-doc-123',
    'createdAt': '2023-01-01T00:00:00.000Z',
    'lastReviewed': null,
    'nextReview': '2023-01-01T00:00:00.000Z',
    'reviewCount': 0,
    'correctCount': 0,
    'easeFactor': 2.5,
    'interval': 1,
  };

  static const Map<String, dynamic> testBattleData = {
    'id': 'test-battle-123',
    'title': 'Math Battle',
    'description': 'Test math battle',
    'subject': 'Mathematics',
    'difficulty': 'intermediate',
    'maxParticipants': 2,
    'timeLimit': 300,
    'isPublic': true,
    'status': 'waiting',
    'creatorId': 'test-user-123',
    'participants': [
      {
        'userId': 'test-user-123',
        'joinedAt': '2023-01-01T00:00:00.000Z',
        'score': 0,
        'isReady': false,
      }
    ],
    'questions': [],
    'createdAt': '2023-01-01T00:00:00.000Z',
    'startedAt': null,
    'endedAt': null,
  };

  static const Map<String, dynamic> testGroupData = {
    'id': 'test-group-123',
    'name': 'Test Study Group',
    'description': 'A test study group',
    'subject': 'Mathematics',
    'isPublic': true,
    'maxMembers': 10,
    'members': ['test-user-123'],
    'admins': ['test-user-123'],
    'createdAt': '2023-01-01T00:00:00.000Z',
    'updatedAt': '2023-01-01T00:00:00.000Z',
  };

  static const Map<String, dynamic> testMessageData = {
    'id': 'test-message-123',
    'groupId': 'test-group-123',
    'senderId': 'test-user-123',
    'content': 'Hello, this is a test message!',
    'type': 'text',
    'timestamp': '2023-01-01T00:00:00.000Z',
    'editedAt': null,
    'reactions': {},
    'replies': [],
    'isPinned': false,
  };

  static const Map<String, dynamic> testNotificationData = {
    'id': 'test-notification-123',
    'userId': 'test-user-123',
    'title': 'Test Notification',
    'body': 'This is a test notification',
    'type': 'info',
    'data': {},
    'sentAt': '2023-01-01T00:00:00.000Z',
    'read': false,
  };
}

/// Mock classes for testing
class MockUser extends Mock implements User {}

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockGoogleSignIn extends Mock implements GoogleSignIn {}
