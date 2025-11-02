import 'package:flutter/material.dart';

/// Centralized Error Messages Library
///
/// Provides friendly, helpful error messages for all error scenarios
/// Following best practices:
/// - Clear and concise
/// - Action-oriented
/// - Friendly tone
/// - No technical jargon
/// - Suggest solutions

class ErrorMessages {
  // Network Errors
  static const String networkUnavailable =
      'No internet connection. Please check your network and try again.';

  static const String networkTimeout =
      'The request took too long. Please try again.';

  static const String serverError =
      'Something went wrong on our end. We\'re working on it!';

  static const String serverUnavailable =
      'Service temporarily unavailable. Please try again in a few moments.';

  // Authentication Errors
  static const String invalidCredentials =
      'Email or password incorrect. Please try again.';

  static const String emailAlreadyInUse =
      'This email is already registered. Try logging in instead.';

  static const String weakPassword =
      'Password too weak. Use at least 8 characters with letters and numbers.';

  static const String sessionExpired =
      'Your session has expired. Please log in again.';

  static const String accountDisabled =
      'This account has been disabled. Contact support for help.';

  // Flashcard Errors
  static const String flashcardLoadFailed =
      'Couldn\'t load flashcards. Pull down to refresh.';

  static const String flashcardCreateFailed =
      'Failed to create flashcard. Please try again.';

  static const String flashcardUpdateFailed =
      'Failed to save changes. Please try again.';

  static const String flashcardDeleteFailed =
      'Couldn\'t delete flashcard. Please try again.';

  static const String noFlashcardsFound =
      'No flashcards yet. Create your first deck to get started!';

  static const String emptyDeck =
      'This deck is empty. Add some flashcards to begin studying.';

  // Exam Errors
  static const String examLoadFailed =
      'Couldn\'t load exam. Pull down to refresh.';

  static const String examCreateFailed =
      'Failed to create exam. Please try again.';

  static const String examSubmitFailed =
      'Failed to submit exam. Your answers are saved - try submitting again.';

  static const String examDeleteFailed =
      'Couldn\'t delete exam. Please try again.';

  static const String noExamsFound =
      'No exams scheduled yet. Create one to start practicing!';

  static const String examNotFound =
      'This exam no longer exists or was removed.';

  // PDF/File Errors
  static const String pdfUploadFailed =
      'Failed to upload PDF. Check file size and format.';

  static const String pdfProcessingFailed =
      'Couldn\'t process PDF. Try a different file or format.';

  static const String fileTooBig =
      'File too large. Please use a file under 10MB.';

  static const String invalidFileFormat =
      'Invalid file format. Please use PDF, DOC, or TXT files.';

  // AI/ChatGPT Errors
  static const String aiServiceUnavailable =
      'AI assistant is temporarily unavailable. Try again soon.';

  static const String aiResponseFailed =
      'Couldn\'t get AI response. Please try rephrasing your question.';

  static const String aiQuotaExceeded =
      'You\'ve reached your daily AI limit. Upgrade for unlimited access.';

  static const String aiInvalidInput =
      'Couldn\'t understand that. Please try asking differently.';

  // Study Session Errors
  static const String studySessionStartFailed =
      'Couldn\'t start study session. Please try again.';

  static const String studySessionSaveFailed =
      'Failed to save progress. Your session will continue.';

  static const String studyDataLoadFailed =
      'Couldn\'t load study data. Pull down to refresh.';

  // Profile/Settings Errors
  static const String profileUpdateFailed =
      'Failed to update profile. Please try again.';

  static const String settingsSaveFailed =
      'Couldn\'t save settings. Please try again.';

  static const String avatarUploadFailed =
      'Failed to upload photo. Try a smaller image.';

  // Sync Errors
  static const String syncFailed =
      'Sync failed. Your changes are saved locally and will sync later.';

  static const String offlineMode =
      'You\'re offline. Some features may be limited.';

  static const String dataConflict =
      'Data conflict detected. We\'ve kept the most recent version.';

  // General Errors
  static const String unknownError =
      'Something unexpected happened. Please try again.';

  static const String permissionDenied =
      'Permission required. Please enable it in settings.';

  static const String featureUnavailable =
      'This feature isn\'t available yet. Stay tuned!';

  static const String maintenanceMode =
      'We\'re doing some maintenance. Be back soon!';

  // Validation Errors
  static const String requiredField = 'This field is required.';

  static const String invalidEmail = 'Please enter a valid email address.';

  static const String invalidUrl = 'Please enter a valid URL.';

  static const String invalidNumber = 'Please enter a valid number.';

  static const String passwordMismatch =
      'Passwords don\'t match. Please check and try again.';

  // Empty States
  static const String noActivity =
      'No recent activity yet. Start studying to see your progress here!';

  static const String noBookmarks =
      'No bookmarks yet. Bookmark important flashcards to find them quickly.';

  static const String noSearchResults =
      'No results found. Try different keywords.';

  static const String noNotifications =
      'You\'re all caught up! No new notifications.';

  /// Get user-friendly error message from exception
  static String fromException(Object error) {
    final errorString = error.toString().toLowerCase();

    // OpenAI API quota/rate limit errors (HTTP 429)
    if (errorString.contains('http 429') ||
        errorString.contains('insufficient_quota') ||
        errorString.contains('quota exceeded') ||
        errorString.contains('rate limit')) {
      return 'The AI service is currently experiencing high demand. Please try again in a few moments.';
    }

    // OpenAI API authentication errors
    if (errorString.contains('http 401') ||
        errorString.contains('invalid api key') ||
        errorString.contains('authentication failed')) {
      return aiServiceUnavailable;
    }

    // General streaming/API errors
    if (errorString.contains('streamingexception') ||
        errorString.contains('api error')) {
      return 'The AI service encountered an issue. Please try again.';
    }

    // Network errors
    if (errorString.contains('network') || errorString.contains('socket')) {
      return networkUnavailable;
    } else if (errorString.contains('timeout')) {
      return networkTimeout;
    } else if (errorString.contains('401') ||
        errorString.contains('unauthorized')) {
      return sessionExpired;
    } else if (errorString.contains('403') ||
        errorString.contains('forbidden')) {
      return permissionDenied;
    } else if (errorString.contains('404') ||
        errorString.contains('not found')) {
      return 'Item not found or no longer exists.';
    } else if (errorString.contains('500') || errorString.contains('server')) {
      return serverError;
    } else if (errorString.contains('503')) {
      return serverUnavailable;
    } else {
      return unknownError;
    }
  }

  /// Get retry message for specific error type
  static String getRetryMessage(String errorType) {
    switch (errorType) {
      case 'network':
        return 'Check your connection and try again';
      case 'server':
        return 'Try again in a few moments';
      case 'auth':
        return 'Please log in again';
      case 'permission':
        return 'Enable permissions in settings';
      default:
        return 'Please try again';
    }
  }

  /// Get helpful tip for error type
  static String? getHelpfulTip(String errorType) {
    switch (errorType) {
      case 'network':
        return 'Tip: You can still study offline with downloaded content!';
      case 'ai_quota':
        return 'Tip: Practice with flashcards while you wait for AI to refresh!';
      case 'file_size':
        return 'Tip: Try compressing your PDF or splitting it into smaller files.';
      default:
        return null;
    }
  }
}

/// Error Severity Levels
enum ErrorSeverity {
  info, // Blue - informational only
  warning, // Yellow - something to be aware of
  error, // Red - something failed
  critical // Red + urgent - critical failure
}

/// Error with additional context
class FlaireError {
  final String message;
  final String? details;
  final ErrorSeverity severity;
  final String? actionLabel;
  final VoidCallback? action;
  final String? helpTip;

  const FlaireError({
    required this.message,
    this.details,
    this.severity = ErrorSeverity.error,
    this.actionLabel,
    this.action,
    this.helpTip,
  });

  /// Create from exception
  factory FlaireError.fromException(
    Object error, {
    String? customMessage,
    VoidCallback? retryAction,
  }) {
    final message = customMessage ?? ErrorMessages.fromException(error);

    return FlaireError(
      message: message,
      details: error.toString(),
      severity: ErrorSeverity.error,
      actionLabel: retryAction != null ? 'Try Again' : null,
      action: retryAction,
    );
  }

  /// Create network error with retry
  factory FlaireError.network({VoidCallback? onRetry}) {
    return FlaireError(
      message: ErrorMessages.networkUnavailable,
      severity: ErrorSeverity.warning,
      actionLabel: 'Retry',
      action: onRetry,
      helpTip: ErrorMessages.getHelpfulTip('network'),
    );
  }

  /// Create auth error
  factory FlaireError.auth({VoidCallback? onLogin}) {
    return FlaireError(
      message: ErrorMessages.sessionExpired,
      severity: ErrorSeverity.error,
      actionLabel: 'Log In',
      action: onLogin,
    );
  }

  /// Create empty state (info severity)
  factory FlaireError.empty(String message, {VoidCallback? onCreate}) {
    return FlaireError(
      message: message,
      severity: ErrorSeverity.info,
      actionLabel: onCreate != null ? 'Create' : null,
      action: onCreate,
    );
  }
}
