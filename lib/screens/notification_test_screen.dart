import 'package:flutter/material.dart';
import '../utils/notification_testing_helper.dart';
import '../core/services/service_registry.dart';
import '../services/notifications/notification_service.dart';
import '../l10n/app_localizations.dart';

/// Quick Notification Test Screen
///
/// Use this screen to test all notifications quickly
/// Access from: Settings > Debug > Test Notifications
class NotificationTestScreen extends StatefulWidget {
  const NotificationTestScreen({Key? key}) : super(key: key);

  @override
  State<NotificationTestScreen> createState() => _NotificationTestScreenState();
}

class _NotificationTestScreenState extends State<NotificationTestScreen> {
  bool _isRunningTests = false;
  String _testResult = '';

  Future<void> _runAllTests() async {
    setState(() {
      _isRunningTests = true;
      _testResult = 'Running all tests...';
    });

    try {
      await NotificationTestingHelper.runAllTests();
      setState(() {
        _testResult = '✅ All tests completed!\nCheck your notification tray.';
      });
    } catch (e) {
      setState(() {
        _testResult = '❌ Error: $e';
      });
    } finally {
      setState(() {
        _isRunningTests = false;
      });
    }
  }

  Future<void> _testSounds() async {
    setState(() {
      _isRunningTests = true;
      _testResult = 'Testing sounds...';
    });

    try {
      await NotificationTestingHelper.testSounds();
      setState(() {
        _testResult =
            '🔊 Sound test complete!\nDid you hear 6 different sounds?';
      });
    } catch (e) {
      setState(() {
        _testResult = '❌ Error: $e';
      });
    } finally {
      setState(() {
        _isRunningTests = false;
      });
    }
  }

  Future<void> _testDeepLinking() async {
    setState(() {
      _isRunningTests = true;
      _testResult = 'Testing deep linking...';
    });

    try {
      await NotificationTestingHelper.testDeepLinking();
      setState(() {
        _testResult =
            '🔗 Deep linking test complete!\nTap notifications to test navigation.';
      });
    } catch (e) {
      setState(() {
        _testResult = '❌ Error: $e';
      });
    } finally {
      setState(() {
        _isRunningTests = false;
      });
    }
  }

  Future<void> _testPriorities() async {
    setState(() {
      _isRunningTests = true;
      _testResult = 'Testing priority levels...';
    });

    try {
      await NotificationTestingHelper.testPriorityLevels();
      setState(() {
        _testResult = '⭐ Priority test complete!\nCheck notification behavior.';
      });
    } catch (e) {
      setState(() {
        _testResult = '❌ Error: $e';
      });
    } finally {
      setState(() {
        _isRunningTests = false;
      });
    }
  }

  Future<void> _sendQuickTest() async {
    setState(() {
      _testResult = 'Sending quick test notification...';
    });

    try {
      await ServiceRegistry.sendNotification(
        userId: 'test_user',
        type: NotificationType.achievementUnlocked,
        title: 'Quick Test! 🎉',
        body: 'If you see this, notifications are working!',
        data: {},
      );

      setState(() {
        _testResult = '✅ Notification sent!\nCheck your device.';
      });
    } catch (e) {
      setState(() {
        _testResult = '❌ Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.notificationTests ?? 'Notification Tests'),
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Quick Test Button
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Icon(Icons.flash_on, size: 48, color: Colors.green),
                    const SizedBox(height: 8),
                    const Text(
                      'Quick Test',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _isRunningTests ? null : _sendQuickTest,
                      icon: const Icon(Icons.notifications_active),
                      label: const Text('Send Test Notification'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              'Comprehensive Tests',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Test All Button
            ElevatedButton.icon(
              onPressed: _isRunningTests ? null : _runAllTests,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Run All Tests (31 notifications)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            const SizedBox(height: 12),

            // Test Sounds
            ElevatedButton.icon(
              onPressed: _isRunningTests ? null : _testSounds,
              icon: const Icon(Icons.volume_up),
              label: const Text('Test Sounds (6 sounds)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            const SizedBox(height: 12),

            // Test Deep Linking
            ElevatedButton.icon(
              onPressed: _isRunningTests ? null : _testDeepLinking,
              icon: const Icon(Icons.link),
              label: const Text('Test Deep Linking'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            const SizedBox(height: 12),

            // Test Priorities
            ElevatedButton.icon(
              onPressed: _isRunningTests ? null : _testPriorities,
              icon: const Icon(Icons.priority_high),
              label: const Text('Test Priority Levels'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            const SizedBox(height: 24),

            // Test Result Display
            if (_testResult.isNotEmpty)
              Card(
                color: Colors.grey.shade100,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Result:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _testResult,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // Instructions
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      '📱 Testing Instructions:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text('1. Test with app OPEN (foreground)'),
                    Text(
                        '2. Press home and test with app MINIMIZED (background)'),
                    Text('3. Force quit app and test when CLOSED (terminated)'),
                    SizedBox(height: 12),
                    Text('4. Tap each notification to test navigation'),
                    Text('5. Listen for sounds (6 different types)'),
                    Text('6. Check badge count on app icon'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // System Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'System Info:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text('• 31 notification types supported'),
                    Text('• 6 custom sound files'),
                    Text('• 4 background jobs scheduled'),
                    Text('• 5 priority levels'),
                    Text('• Deep linking to 13+ screens'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
