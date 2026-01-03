import 'dart:io';
import '../services/rate_limiting_service.dart';
import '../services/ai/claude_service.dart';
import 'logger.dart';

/// Enhanced error handling service for better user experience
/// Provides user-friendly messages for API errors, network issues, and rate limits
class EnhancedErrorHandler {
  static String getUserFriendlyMessage(dynamic error) {
    if (error is ClaudeException) {
      return _handleClaudeError(error);
    }

    if (error is RateLimitException) {
      return _handleRateLimitError(error);
    }

    if (error is SocketException) {
      return _handleNetworkError(error);
    }

    if (error.toString().contains('permission-denied')) {
      return _handleFirestorePermissionError();
    }

    if (error.toString().contains('PERMISSION_DENIED')) {
      return _handleFirestorePermissionError();
    }

    if (error.toString().contains('quota exceeded') ||
        error.toString().contains('quota') ||
        error.toString().contains('billing')) {
      return _handleQuotaError();
    }

    // Generic error handling
    Logger.warning('Unhandled error type: ${error.runtimeType}');
    return _getGenericErrorMessage();
  }

  static String _handleClaudeError(ClaudeException error) {
    if (error.statusCode == 429) {
      return '''
🚦 **AI Service Temporarily Busy**

We're processing a lot of requests right now. This helps ensure the best quality responses for everyone.

**What you can do:**
• Wait 1-2 minutes and try again
• For large documents, try processing smaller sections
• Consider using background processing mode

**Why this happens:**
Our AI service has usage limits to maintain quality and prevent overload.
      '''
          .trim();
    }

    if (error.statusCode == 401) {
      return '''
🔑 **Authentication Error**

There's an issue with the AI service connection.

**What you can do:**
• Try again in a few moments
• Contact support if this persists

**This is likely temporary** and should resolve automatically.
      '''
          .trim();
    }

    if (error.statusCode == 500 ||
        (error.statusCode != null && error.statusCode! >= 500)) {
      return '''
⚙️ **AI Service Temporarily Unavailable**

The AI service is experiencing technical difficulties.

**What you can do:**
• Try again in 2-3 minutes
• The issue is likely temporary
• Your data is safe and saved

**We're working on it** - these issues usually resolve quickly.
      '''
          .trim();
    }

    return '''
🤖 **AI Service Issue**

${error.message}

**Try again** in a moment. If this persists, contact support.
    '''
        .trim();
  }

  static String _handleRateLimitError(RateLimitException error) {
    final retryMinutes = error.retryAfter?.inMinutes ?? 1;

    return '''
⏱️ **Please Slow Down a Bit**

You're using the app very actively! This is great, but we need to pace the requests.

**Wait time:** ~$retryMinutes minute${retryMinutes == 1 ? '' : 's'}

**What you can do:**
• Use background processing for large tasks
• Process documents in smaller chunks
• Take a quick break ☕

**Why this happens:**
Rate limits ensure fair usage and maintain service quality for all users.
    '''
        .trim();
  }

  static String _handleNetworkError(SocketException error) {
    return '''
🌐 **Connection Issue**

Can't reach our servers right now.

**What to check:**
• Your internet connection
• WiFi or mobile data is working
• Try again in a moment

**What's saved:**
Your work is automatically saved locally and will sync when connection returns.

**Tip:** Background processing will resume automatically when you're back online.
    '''
        .trim();
  }

  static String _handleFirestorePermissionError() {
    return '''
🔒 **Sync Issue**

There's a temporary permission issue with data sync.

**What's happening:**
• Your data is safe on your device
• Syncing will resume automatically
• Try restarting the app

**Background processing** will continue once sync is restored.

**If this persists:** Contact support with the time this occurred.
    '''
        .trim();
  }

  static String _handleQuotaError() {
    return '''
📊 **Service Quota Reached**

The AI service has reached its daily usage limit.

**What you can do:**
• Try again tomorrow
• Use offline features like reviewing flashcards
• Background processing will resume automatically

**This is temporary** and resets daily at midnight UTC.

**Your data is safe** - nothing is lost during quota limits.
    '''
        .trim();
  }

  static String _getGenericErrorMessage() {
    return '''
⚠️ **Something Went Wrong**

An unexpected issue occurred.

**What you can do:**
• Try the action again
• Restart the app if needed
• Your data is safe

**If this keeps happening:** Please contact support with details about what you were doing.
    '''
        .trim();
  }

  /// Get action-specific recovery suggestions
  static List<String> getRecoverySuggestions(dynamic error, String action) {
    List<String> suggestions = [];

    if (error is ClaudeException && error.statusCode == 429) {
      suggestions.addAll([
        'Use background processing mode',
        'Process smaller sections at a time',
        'Wait 1-2 minutes before retrying',
        'Switch to reviewing existing content',
      ]);
    }

    if (error is RateLimitException) {
      suggestions.addAll([
        'Take a short break (${error.retryAfter?.inMinutes ?? 1} min)',
        'Review flashcards while waiting',
        'Use offline study features',
        'Enable background processing for large tasks',
      ]);
    }

    if (error is SocketException) {
      suggestions.addAll([
        'Check your internet connection',
        'Try switching between WiFi and mobile data',
        'Move to an area with better signal',
        'Background tasks will resume when online',
      ]);
    }

    if (action.contains('upload') || action.contains('process')) {
      suggestions.addAll([
        'Try processing in smaller chunks',
        'Use background processing mode',
        'Ensure stable internet connection',
      ]);
    }

    if (suggestions.isEmpty) {
      suggestions.addAll([
        'Try the action again',
        'Restart the app if needed',
        'Check your internet connection',
        'Contact support if this persists',
      ]);
    }

    return suggestions;
  }

  /// Get estimated recovery time
  static Duration getEstimatedRecoveryTime(dynamic error) {
    if (error is ClaudeException && error.statusCode == 429) {
      return Duration(minutes: 2);
    }

    if (error is RateLimitException) {
      return error.retryAfter ?? Duration(minutes: 1);
    }

    if (error is SocketException) {
      return Duration(seconds: 30);
    }

    return Duration(minutes: 1);
  }

  /// Check if error is retryable
  static bool isRetryable(dynamic error) {
    if (error is ClaudeException) {
      return error.statusCode == 429 ||
          error.statusCode == 500 ||
          error.statusCode == 502 ||
          error.statusCode == 503;
    }

    if (error is RateLimitException) {
      return true;
    }

    if (error is SocketException) {
      return true;
    }

    return false;
  }
}

/// Enhanced exception for user-friendly error handling
class UserFriendlyException implements Exception {
  final String userMessage;
  final String technicalMessage;
  final List<String> recoverySuggestions;
  final Duration? retryAfter;
  final bool isRetryable;

  UserFriendlyException({
    required this.userMessage,
    required this.technicalMessage,
    this.recoverySuggestions = const [],
    this.retryAfter,
    this.isRetryable = true,
  });

  @override
  String toString() => technicalMessage;
}
