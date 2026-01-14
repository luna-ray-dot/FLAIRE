import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/enhanced_error_handler.dart';

/// User-friendly error display widget with recovery actions
class ErrorDisplayWidget extends StatelessWidget {
  final dynamic error;
  final String? context;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;
  final bool showTechnicalDetails;

  const ErrorDisplayWidget({
    super.key,
    required this.error,
    this.context,
    this.onRetry,
    this.onDismiss,
    this.showTechnicalDetails = false,
  });

  @override
  Widget build(BuildContext context) {
    final userMessage = EnhancedErrorHandler.getUserFriendlyMessage(error);
    final suggestions = EnhancedErrorHandler.getRecoverySuggestions(
        error, this.context ?? 'general');
    final isRetryable = EnhancedErrorHandler.isRetryable(error);
    final recoveryTime = EnhancedErrorHandler.getEstimatedRecoveryTime(error);

    return Card(
      elevation: 4,
      margin: EdgeInsets.all(16),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Main error message
            Text(
              userMessage,
              style: Theme.of(context).textTheme.bodyLarge,
            ),

            SizedBox(height: 16),

            // Recovery suggestions
            if (suggestions.isNotEmpty) ...[
              Text(
                'What you can do:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              SizedBox(height: 8),
              ...suggestions.map((suggestion) => Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        Expanded(child: Text(suggestion)),
                      ],
                    ),
                  )),
              SizedBox(height: 16),
            ],

            // Action buttons
            Row(
              children: [
                if (isRetryable && onRetry != null) ...[
                  ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: Icon(Icons.refresh),
                    label: Text('Try Again'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  SizedBox(width: 8),
                ],

                OutlinedButton(
                  onPressed: onDismiss ?? () => Navigator.of(context).pop(),
                  child: Text('Dismiss'),
                ),

                Spacer(),

                // Copy error details button
                if (showTechnicalDetails)
                  IconButton(
                    onPressed: () => _copyErrorDetails(context),
                    icon: Icon(Icons.copy),
                    tooltip: 'Copy technical details',
                  ),
              ],
            ),

            // Technical details (collapsible)
            if (showTechnicalDetails) ...[
              SizedBox(height: 16),
              ExpansionTile(
                title: Text('Technical Details'),
                children: [
                  SelectableText(
                    error.toString(),
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],

            // Recovery time indicator
            if (isRetryable && recoveryTime.inSeconds > 0) ...[
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color:
                      Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 16,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Try again in ${_formatDuration(recoveryTime)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _copyErrorDetails(BuildContext context) {
    Clipboard.setData(ClipboardData(text: error.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error details copied to clipboard')),
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m';
    } else {
      return '${duration.inSeconds}s';
    }
  }
}

/// Show error dialog with enhanced error handling
class ErrorDialogHelper {
  static Future<void> showErrorDialog(
    BuildContext context, {
    required dynamic error,
    String? actionContext,
    VoidCallback? onRetry,
    bool showTechnicalDetails = false,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          contentPadding: EdgeInsets.zero,
          content: ErrorDisplayWidget(
            error: error,
            context: actionContext,
            onRetry: onRetry,
            onDismiss: () => Navigator.of(context).pop(),
            showTechnicalDetails: showTechnicalDetails,
          ),
        );
      },
    );
  }

  /// Show error snackbar for less critical errors
  static void showErrorSnackbar(
    BuildContext context, {
    required dynamic error,
    VoidCallback? onRetry,
  }) {
    final userMessage = EnhancedErrorHandler.getUserFriendlyMessage(error);
    final firstLine = userMessage.split('\n').first;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(firstLine),
        duration: Duration(seconds: 6),
        action: onRetry != null && EnhancedErrorHandler.isRetryable(error)
            ? SnackBarAction(
                label: 'Retry',
                onPressed: onRetry,
              )
            : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show error bottom sheet for detailed error information
  static Future<void> showErrorBottomSheet(
    BuildContext context, {
    required dynamic error,
    String? actionContext,
    VoidCallback? onRetry,
  }) async {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              child: ErrorDisplayWidget(
                error: error,
                context: actionContext,
                onRetry: onRetry,
                onDismiss: () => Navigator.of(context).pop(),
                showTechnicalDetails: true,
              ),
            );
          },
        );
      },
    );
  }
}
