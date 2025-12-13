import 'package:flutter/material.dart';
import 'environment_config.dart';

class AppConfig {
  // App Information
  static const String appName = 'Flaire';
  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';
  static const String appDescription = 'AI-Powered Study Platform';

  // Colors
  static const Color primaryColor = Color(0xFF2563EB);
  static const Color accentColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color errorColor = Color(0xFFEF4444);
  static const Color successColor = Color(0xFF10B981);
  static const Color infoColor = Color(0xFF3B82F6);

  // Text Styles
  static const TextStyle headingStyle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: Colors.black87,
  );

  static const TextStyle subheadingStyle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Colors.black87,
  );

  static const TextStyle bodyStyle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: Colors.black87,
  );

  static const TextStyle captionStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: Colors.black54,
  );

  // Spacing
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingXLarge = 32.0;

  static const double marginSmall = 8.0;
  static const double marginMedium = 16.0;
  static const double marginLarge = 24.0;
  static const double marginXLarge = 32.0;

  // Border Radius
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 24.0;

  // Animation Durations
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationMedium = Duration(milliseconds: 300);
  static const Duration animationSlow = Duration(milliseconds: 500);

  // File Upload
  static const List<String> allowedFileTypes = ['pdf', 'docx', 'txt'];
  static const int maxFileSize = 50 * 1024 * 1024; // 50MB
  static const int maxFilesPerUpload = 5;

  // Study Settings
  static const int maxFlashcardsPerDocument = 100;
  static const int maxSubjectsPerUser = 20;
  static const int maxBattlesPerUser = 10;
  static const int defaultQuestionCount = 10;
  static const int defaultTimePerQuestion = 15;

  // Spaced Repetition
  static const double initialEaseFactor = 2.5;
  static const int initialInterval = 1;
  static const int maxInterval = 365;
  static const double minEaseFactor = 1.3;

  // Battle Settings
  static const int maxBattleParticipants = 2;
  static const int minBattleParticipants = 2;
  static const Duration battleTimeout = Duration(minutes: 30);
  static const Duration questionTimeout = Duration(seconds: 30);

  // Timetable Settings
  static const int maxStudyHoursPerDay = 8;
  static const int minStudyHoursPerDay = 1;
  static const int maxStudySessionsPerDay = 10;

  // Cache Settings
  static const Duration cacheExpiration = Duration(hours: 24);
  static const int maxCacheSize = 100 * 1024 * 1024; // 100MB

  // API Settings
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(minutes: 5);
  static const int maxRetryAttempts = 3;

  // UI Settings
  static const double cardElevation = 2.0;
  static const double buttonElevation = 1.0;
  static const double appBarElevation = 0.0;

  // Validation Rules
  static bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  static bool isValidPassword(String password) {
    return password.length >= 8;
  }

  static bool isValidFileSize(int bytes) {
    return bytes <= maxFileSize;
  }

  static bool isValidFileType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    return allowedFileTypes.contains(extension);
  }

  static bool isValidSubjectName(String name) {
    return name.trim().length >= 2 && name.trim().length <= 50;
  }

  static bool isValidBattleName(String name) {
    return name.trim().length >= 3 && name.trim().length <= 50;
  }

  // Default Values
  static const String defaultSubjectColor = '#2563EB';
  static const String defaultSubjectIcon = 'school';
  static const String defaultDifficulty = 'medium';
  static const String defaultLearningStyle = 'visual';

  // Error Messages
  static const String errorGeneric = 'An error occurred. Please try again.';
  static const String errorNetwork =
      'Network error. Please check your internet connection.';
  static const String errorAuth = 'Authentication error. Please log in again.';
  static const String errorPermission =
      'You don\'t have permission to perform this action.';
  static const String errorFileSize =
      'File size exceeds the maximum limit of 50MB.';
  static const String errorFileType =
      'File type not supported. Please upload PDF, DOCX, or TXT files.';
  static const String errorValidation =
      'Please check your input and try again.';

  // Success Messages
  static const String successRegistration = 'Account created successfully!';
  static const String successLogin = 'Welcome back!';
  static const String successLogout = 'Logged out successfully';
  static const String successUpload = 'File uploaded successfully!';
  static const String successFlashcard = 'Flashcards generated successfully!';
  static const String successBattle = 'Battle created successfully!';
  static const String successTimetable = 'Timetable generated successfully!';

  // Loading Messages
  static const String loadingUpload = 'Uploading file...';
  static const String loadingProcessing = 'Processing document...';
  static const String loadingGenerating = 'Generating flashcards...';
  static const String loadingCreating = 'Creating battle...';
  static const String loadingGeneratingTimetable = 'Generating timetable...';

  // Feature Flags
  static bool get enableAnalytics => EnvironmentConfig.isProduction;
  static bool get enableCrashReporting => EnvironmentConfig.isProduction;
  static bool get enableDebugLogging => EnvironmentConfig.isDevelopment;
  static bool get enablePerformanceMonitoring => EnvironmentConfig.isProduction;

  // Development Settings
  static bool get enableMockData => EnvironmentConfig.isDevelopment;
  static bool get enableDebugUI => EnvironmentConfig.isDevelopment;
  static bool get enableVerboseLogging => EnvironmentConfig.isDevelopment;

  // Production Settings
  static bool get enableErrorReporting => EnvironmentConfig.isProduction;
  static bool get enableUserAnalytics => EnvironmentConfig.isProduction;
  static bool get enablePerformanceTracking => EnvironmentConfig.isProduction;
}
