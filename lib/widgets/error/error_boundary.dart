import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Error boundary widget to catch and display errors gracefully
class ErrorBoundary extends StatefulWidget {
  const ErrorBoundary({
    super.key,
    required this.child,
    this.fallback,
    this.onError,
  });
  final Widget child;
  final Widget? fallback;
  final VoidCallback? onError;

  @override
  State<ErrorBoundary> createState() => _ErrorBoundaryState();
}

class _ErrorBoundaryState extends State<ErrorBoundary> {
  bool _hasError = false;
  String? _errorMessage;
  String? _errorDetails;

  FlutterExceptionHandler? _previousOnError;

  @override
  void initState() {
    super.initState();

    // Capture framework-level errors so we can render a fallback UI instead of
    // letting the subtree crash in a way that can leave Navigator history empty.
    _previousOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      _previousOnError?.call(details);

      // Avoid setState after dispose.
      if (!mounted) return;

      setState(() {
        _hasError = true;
        _errorMessage = details.exceptionAsString();
        _errorDetails = details.stack?.toString();
      });

      widget.onError?.call();
    };
  }

  @override
  void dispose() {
    // Restore previous handler to avoid side effects if widget is removed.
    FlutterError.onError = _previousOnError;
    super.dispose();
  }

  // Errors can be set explicitly by child widgets via provided callbacks if needed

  void _resetError() {
    setState(() {
      _hasError = false;
      _errorMessage = null;
      _errorDetails = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      // Important: don't return the original failing subtree. Also avoid
      // depending on an existing Navigator that may already be in a bad state.
      return widget.fallback ?? _buildFatalFallbackApp();
    }

    return widget.child;
  }

  Widget _buildFatalFallbackApp() {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: _buildErrorWidget(),
    );
  }

  Widget _buildErrorWidget() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Error Icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.errorColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusXL),
                  ),
                  child: const Icon(
                    Icons.error_outline,
                    size: 40,
                    color: AppTheme.errorColor,
                  ),
                ),

                const SizedBox(height: AppTheme.spacingXL),

                // Error Title
                const Text(
                  'Something went wrong',
                  style: AppTheme.headline3,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: AppTheme.spacingM),

                // Error Message
                Text(
                  _errorMessage ?? 'An unexpected error occurred',
                  style: AppTheme.bodyLarge.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: AppTheme.spacingXL),

                // Retry Button
                ElevatedButton(
                  onPressed: _resetError,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingXL,
                      vertical: AppTheme.spacingM,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                  ),
                  child: const Text('Try Again'),
                ),

                const SizedBox(height: AppTheme.spacingM),

                // Report Issue Button
                TextButton(
                  onPressed: () {
                    _showErrorDetails();
                  },
                  child: Text(
                    'Report Issue',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showErrorDetails() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Error:',
                style: AppTheme.labelLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppTheme.spacingS),
              Text(
                _errorMessage ?? 'No error message available',
                style: AppTheme.bodySmall,
              ),
              if (_errorDetails != null) ...[
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  'Stack Trace:',
                  style: AppTheme.labelLarge.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  _errorDetails!,
                  style: AppTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _resetError();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
