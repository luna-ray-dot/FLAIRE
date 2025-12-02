import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/observer_mode_provider.dart';

/// View-only mode banner
/// Displayed at the top of all screens when in observer mode
class ViewOnlyModeBanner extends StatelessWidget {
  const ViewOnlyModeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ObserverModeProvider>(
      builder: (context, observerProvider, child) {
        if (!observerProvider.isObserverMode) {
          return const SizedBox.shrink();
        }

        return Material(
          elevation: 4,
          color: Colors.orange,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  const Icon(
                    Icons.visibility,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'VIEW-ONLY MODE',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        FutureBuilder<String>(
                          future: _getStudentName(
                            context,
                            observerProvider.studentId,
                          ),
                          builder: (context, snapshot) {
                            final studentName = snapshot.data ?? 'Student';
                            return Text(
                              'Viewing $studentName\'s account (read-only)',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      _showExitDialog(context, observerProvider);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.black.withValues(alpha: 0.2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    child: const Text('Exit'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<String> _getStudentName(
      BuildContext context, String? studentId) async {
    if (studentId == null) return 'Student';

    try {
      // In a real app, you'd fetch the student's name from Firestore
      // For now, return a placeholder
      return 'Student';
    } catch (e) {
      return 'Student';
    }
  }

  void _showExitDialog(
    BuildContext context,
    ObserverModeProvider observerProvider,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.exit_to_app, color: Colors.orange),
            SizedBox(width: 8),
            Text('Exit View-Only Mode?'),
          ],
        ),
        content: const Text(
          'You will return to your own account. You can re-enter view-only mode from the Parent Dashboard.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              observerProvider.disableObserverMode();
              Navigator.pop(context);
              Navigator.of(context).pushNamedAndRemoveUntil(
                '/parent-observer-dashboard',
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }
}

/// View-only mode wrapper for screens
/// Wraps screen content and disables all input interactions
class ViewOnlyModeWrapper extends StatelessWidget {
  final Widget child;
  final bool allowNavigation;

  const ViewOnlyModeWrapper({
    super.key,
    required this.child,
    this.allowNavigation = true,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<ObserverModeProvider>(
      builder: (context, observerProvider, _) {
        if (!observerProvider.isObserverMode) {
          // Normal mode - no restrictions
          return child;
        }

        // Observer mode - make everything read-only
        return AbsorbPointer(
          absorbing: true, // Disable all touch interactions
          child: Stack(
            children: [
              Opacity(
                opacity: 0.95, // Slight dimming to indicate read-only
                child: child,
              ),
              // Allow taps on navigation elements only
              if (allowNavigation)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: false,
                    child: Container(
                      color: Colors.transparent,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Disables buttons and form inputs in observer mode
class ViewOnlyInput extends StatelessWidget {
  final Widget child;

  const ViewOnlyInput({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Consumer<ObserverModeProvider>(
      builder: (context, observerProvider, _) {
        if (!observerProvider.isObserverMode) {
          return child;
        }

        // In observer mode, disable input
        return AbsorbPointer(
          absorbing: true,
          child: Opacity(
            opacity: 0.6,
            child: child,
          ),
        );
      },
    );
  }
}

/// Shows a tooltip when user tries to interact in observer mode
class ViewOnlyTooltip extends StatelessWidget {
  final Widget child;
  final String? message;

  const ViewOnlyTooltip({
    super.key,
    required this.child,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<ObserverModeProvider>(
      builder: (context, observerProvider, _) {
        if (!observerProvider.isObserverMode) {
          return child;
        }

        return GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.lock, color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      message ?? 'This action is disabled in view-only mode',
                    ),
                  ],
                ),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          child: AbsorbPointer(
            child: Opacity(
              opacity: 0.6,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
