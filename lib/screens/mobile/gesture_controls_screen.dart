import 'package:flutter/material.dart';
import 'dart:ui' show ImageFilter;
import 'package:provider/provider.dart';
import '../../services/mobile_first_service.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
// Removed unused imports

class GestureControlsScreen extends StatefulWidget {
  const GestureControlsScreen({super.key});

  @override
  State<GestureControlsScreen> createState() => _GestureControlsScreenState();
}

class _GestureControlsScreenState extends State<GestureControlsScreen> {
  bool _gesturesEnabled = true;
  double _gestureSensitivity = 0.5;

  @override
  void initState() {
    super.initState();
    _loadGestureSettings();
  }

  Future<void> _loadGestureSettings() async {
    final service = context.read<MobileFirstService>();
    await service.loadGestureSettings();

    if (mounted) {
      setState(() {
        _gesturesEnabled = service.gesturesEnabled;
        _gestureSensitivity = service.gestureSensitivity;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Gesture Controls',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveGestureSettings,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Frosted info banner (uses dart:ui ImageFilter.blur)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    'Track your progress and explore features.',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            _buildGestureToggle(),
            const SizedBox(height: 24),
            _buildGestureSensitivity(),
            const SizedBox(height: 24),
            _buildAvailableGestures(),
            const SizedBox(height: 24),
            _buildGestureTutorial(),
          ],
        ),
      ),
    );
  }

  Widget _buildGestureToggle() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.touch_app,
              color: _gesturesEnabled ? Colors.green : Colors.grey,
              size: 32,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gesture Controls',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    _gesturesEnabled
                        ? 'Enabled - Use gestures to navigate and control the app'
                        : 'Disabled - Enable to use gesture controls',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _gesturesEnabled,
              onChanged: _toggleGestures,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGestureSensitivity() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gesture Sensitivity',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Low'),
                Text(
                  _gestureSensitivity < 0.3
                      ? 'Low'
                      : _gestureSensitivity < 0.7
                          ? 'Medium'
                          : 'High',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                ),
                const Text('High'),
              ],
            ),
            Slider(
              value: _gestureSensitivity,
              min: 0.0,
              max: 1.0,
              divisions: 10,
              onChanged: _gesturesEnabled
                  ? (value) {
                      setState(() {
                        _gestureSensitivity = value;
                      });
                    }
                  : null,
            ),
            Text(
              'Adjust how sensitive the app is to your gestures. Higher sensitivity means smaller movements will be detected.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableGestures() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Available Gestures',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildGestureItem(
              'Swipe Right',
              'Go back to previous screen',
              Icons.arrow_back,
              Colors.blue,
            ),
            _buildGestureItem(
              'Swipe Left',
              'Go forward or next item',
              Icons.arrow_forward,
              Colors.blue,
            ),
            _buildGestureItem(
              'Swipe Up',
              'Scroll up or show more options',
              Icons.keyboard_arrow_up,
              Colors.green,
            ),
            _buildGestureItem(
              'Swipe Down',
              'Scroll down or refresh',
              Icons.keyboard_arrow_down,
              Colors.green,
            ),
            _buildGestureItem(
              'Pinch In',
              'Zoom out or minimize',
              Icons.zoom_out,
              Colors.orange,
            ),
            _buildGestureItem(
              'Pinch Out',
              'Zoom in or expand',
              Icons.zoom_in,
              Colors.orange,
            ),
            _buildGestureItem(
              'Double Tap',
              'Select or activate item',
              Icons.touch_app,
              Colors.purple,
            ),
            _buildGestureItem(
              'Long Press',
              'Show context menu or options',
              Icons.more_horiz,
              Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGestureItem(
      String gesture, String description, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gesture,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),
          Switch(
            value: true, // This would come from gesture settings
            onChanged: _gesturesEnabled
                ? (value) {
                    // Toggle individual gesture
                  }
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildGestureTutorial() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gesture Tutorial',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Learn how to use gestures effectively:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            _buildTutorialStep(
              '1',
              'Start with simple swipes',
              'Try swiping right to go back or left to go forward in the app.',
            ),
            _buildTutorialStep(
              '2',
              'Practice pinch gestures',
              'Use pinch in/out to zoom in study materials or flashcards.',
            ),
            _buildTutorialStep(
              '3',
              'Use double tap for quick actions',
              'Double tap on flashcards to flip them or on study items to select them.',
            ),
            _buildTutorialStep(
              '4',
              'Long press for options',
              'Long press on any item to see additional options or context menus.',
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _startGestureTutorial,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Interactive Tutorial'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTutorialStep(String number, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleGestures(bool enabled) async {
    final service = context.read<MobileFirstService>();

    try {
      await service.toggleGestures(enabled);

      setState(() {
        _gesturesEnabled = enabled;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(enabled
                ? 'Gesture controls enabled!'
                : 'Gesture controls disabled!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to toggle gestures: $e')),
        );
      }
    }
  }

  Future<void> _saveGestureSettings() async {
    final service = context.read<MobileFirstService>();

    try {
      await service.saveGestureSettings(
        enabled: _gesturesEnabled,
        sensitivity: _gestureSensitivity,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gesture settings saved!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save settings: $e')),
        );
      }
    }
  }

  void _startGestureTutorial() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Interactive Gesture Tutorial'),
        content: const Text(
          'This will start an interactive tutorial to help you learn gesture controls. '
          'You\'ll be guided through each gesture with visual feedback.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Gesture tutorial started!')),
              );
            },
            child: const Text('Start Tutorial'),
          ),
        ],
      ),
    );
  }
}
