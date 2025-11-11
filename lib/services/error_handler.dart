import 'package:flutter/material.dart';
import '../utils/logger.dart';
import '../config/responsive_typography.dart';

/// Enterprise-standard Error Handling Service
///
/// Provides consistent error handling across the app with:
/// - Standardized error messages
/// - Retry functionality
/// - Consistent UI (SnackBar vs Dialog)
/// - Error logging
/// - Network error detection
///
/// Usage:
/// ```dart
/// try {
///   await someOperation();
/// } catch (e) {
///   ErrorHandler.show(
///     context: context,
///     error: e,
///     onRetry: () => someOperation(),
///   );
/// }
/// ```
class ErrorHandler {
  /// Show error with automatic type detection (SnackBar or Dialog)
  static void show({
    required BuildContext context,
    required dynamic error,
    String? title,
    String? message,
    VoidCallback? onRetry,
    ErrorSeverity severity = ErrorSeverity.error,
    bool useDialog = false,
  }) {
    // Log error
    _logError(error, severity);

    // Generate user-friendly message
    final errorMessage = message ?? _getUserFriendlyMessage(error);

    // Show UI based on severity and preference
    if (useDialog || severity == ErrorSeverity.critical) {
      _showErrorDialog(
        context: context,
        title: title ?? _getTitle(severity),
        message: errorMessage,
        onRetry: onRetry,
        severity: severity,
      );
    } else {
      _showErrorSnackBar(
        context: context,
        message: errorMessage,
        onRetry: onRetry,
        severity: severity,
      );
    }
  }

  /// Show error SnackBar
  static void _showErrorSnackBar({
    required BuildContext context,
    required String message,
    VoidCallback? onRetry,
    ErrorSeverity severity = ErrorSeverity.error,
  }) {
    final color = _getColor(severity);
    final icon = _getIcon(severity);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: color,
        duration: _getDuration(severity),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        action: onRetry != null
            ? SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
      ),
    );
  }

  /// Show error Dialog
  static void _showErrorDialog({
    required BuildContext context,
    required String title,
    required String message,
    VoidCallback? onRetry,
    ErrorSeverity severity = ErrorSeverity.error,
  }) {
    final color = _getColor(severity);
    final icon = _getIcon(severity);

    showDialog(
      context: context,
      barrierDismissible: severity != ErrorSeverity.critical,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: ResponsiveTypography.title2(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: ResponsiveTypography.body1(context),
            ),
            if (_isNetworkError(message)) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Colors.blue, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Check your internet connection',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Colors.blue[800],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (severity != ErrorSeverity.critical)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Dismiss'),
            ),
          if (onRetry != null)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onRetry();
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  /// Show success message
  static void showSuccess({
    required BuildContext context,
    required String message,
    Duration? duration,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: duration ?? const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  /// Show info message
  static void showInfo({
    required BuildContext context,
    required String message,
    VoidCallback? onAction,
    String? actionLabel,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        action: onAction != null
            ? SnackBarAction(
                label: actionLabel ?? 'Action',
                textColor: Colors.white,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }

  /// Show warning message
  static void showWarning({
    required BuildContext context,
    required String message,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // Private helper methods

  static void _logError(dynamic error, ErrorSeverity severity) {
    switch (severity) {
      case ErrorSeverity.info:
        Logger.info('Error: $error');
        break;
      case ErrorSeverity.warning:
        Logger.warning('Warning: $error');
        break;
      case ErrorSeverity.error:
        Logger.error('Error: $error');
        break;
      case ErrorSeverity.critical:
        Logger.error('CRITICAL ERROR: $error');
        break;
    }
  }

  static String _getUserFriendlyMessage(dynamic error) {
    final errorString = error.toString().toLowerCase();

    // Network errors
    if (errorString.contains('socket') ||
        errorString.contains('network') ||
        errorString.contains('connection') ||
        errorString.contains('timeout')) {
      return 'Network error. Please check your connection and try again.';
    }

    // Firestore errors
    if (errorString.contains('firestore') || errorString.contains('firebase')) {
      return 'Database error. Please try again later.';
    }

    // Permission errors
    if (errorString.contains('permission') || errorString.contains('denied')) {
      return 'Access denied. You may not have permission for this action.';
    }

    // Not found errors
    if (errorString.contains('not found') || errorString.contains('404')) {
      return 'Resource not found. It may have been deleted.';
    }

    // Authentication errors
    if (errorString.contains('auth') ||
        errorString.contains('login') ||
        errorString.contains('token')) {
      return 'Authentication error. Please log in again.';
    }

    // Generic error
    return 'Something went wrong. Please try again.';
  }

  static String _getTitle(ErrorSeverity severity) {
    switch (severity) {
      case ErrorSeverity.info:
        return 'Information';
      case ErrorSeverity.warning:
        return 'Warning';
      case ErrorSeverity.error:
        return 'Error';
      case ErrorSeverity.critical:
        return 'Critical Error';
    }
  }

  static Color _getColor(ErrorSeverity severity) {
    switch (severity) {
      case ErrorSeverity.info:
        return Colors.blue;
      case ErrorSeverity.warning:
        return Colors.orange;
      case ErrorSeverity.error:
        return Colors.red;
      case ErrorSeverity.critical:
        return Colors.red[900]!;
    }
  }

  static IconData _getIcon(ErrorSeverity severity) {
    switch (severity) {
      case ErrorSeverity.info:
        return Icons.info;
      case ErrorSeverity.warning:
        return Icons.warning;
      case ErrorSeverity.error:
        return Icons.error;
      case ErrorSeverity.critical:
        return Icons.error_outline;
    }
  }

  static Duration _getDuration(ErrorSeverity severity) {
    switch (severity) {
      case ErrorSeverity.info:
        return const Duration(seconds: 3);
      case ErrorSeverity.warning:
        return const Duration(seconds: 4);
      case ErrorSeverity.error:
        return const Duration(seconds: 5);
      case ErrorSeverity.critical:
        return const Duration(seconds: 8);
    }
  }

  static bool _isNetworkError(String message) {
    final lowerMessage = message.toLowerCase();
    return lowerMessage.contains('network') ||
        lowerMessage.contains('connection') ||
        lowerMessage.contains('internet') ||
        lowerMessage.contains('timeout');
  }
}

/// Error severity levels
enum ErrorSeverity {
  info,
  warning,
  error,
  critical,
}

/// Common error types for quick access
class CommonErrors {
  static void networkError(BuildContext context, {VoidCallback? onRetry}) {
    ErrorHandler.show(
      context: context,
      error: 'Network connection failed',
      title: 'No Internet',
      message: 'Please check your internet connection and try again',
      onRetry: onRetry,
      severity: ErrorSeverity.error,
      useDialog: true,
    );
  }

  static void authError(BuildContext context) {
    ErrorHandler.show(
      context: context,
      error: 'Authentication failed',
      title: 'Login Required',
      message: 'Please log in to continue',
      severity: ErrorSeverity.warning,
      useDialog: true,
    );
  }

  static void permissionError(BuildContext context) {
    ErrorHandler.show(
      context: context,
      error: 'Permission denied',
      message: 'You don\'t have permission to perform this action',
      severity: ErrorSeverity.warning,
    );
  }

  static void notFoundError(BuildContext context, String resourceName) {
    ErrorHandler.show(
      context: context,
      error: 'Resource not found',
      message: '$resourceName not found. It may have been deleted.',
      severity: ErrorSeverity.error,
    );
  }

  static void genericError(BuildContext context, {VoidCallback? onRetry}) {
    ErrorHandler.show(
      context: context,
      error: 'Unknown error',
      message: 'Something went wrong. Please try again.',
      onRetry: onRetry,
      severity: ErrorSeverity.error,
    );
  }
}
