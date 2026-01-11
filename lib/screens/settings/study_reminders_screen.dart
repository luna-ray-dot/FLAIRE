import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/ui/glass_card.dart';

class StudyRemindersScreen extends StatefulWidget {
  const StudyRemindersScreen({super.key});

  @override
  State<StudyRemindersScreen> createState() => _StudyRemindersScreenState();
}

class _StudyRemindersScreenState extends State<StudyRemindersScreen> {
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _isEnabled = true;
  TimeOfDay _morningTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _eveningTime = const TimeOfDay(hour: 19, minute: 0);
  bool _morningReminder = true;
  bool _eveningReminder = true;
  bool _weeklyGoalReminder = true;
  bool _streakReminder = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _loadSettings();
  }

  Future<void> _initializeNotifications() async {
    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(initSettings);
  }

  Future<void> _loadSettings() async {
    // Load saved settings from SharedPreferences
    // This would typically load from local storage
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Gradient background matching onboarding
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(
              'Study Reminders',
              style: glassTextStyle(
                ResponsiveTypography.headline1(context),
                color: Colors.white,
              ),
            ),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Frosted banner for context
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        'Set up morning/evening reminders and weekly nudges.',
                        style: glassTextStyle(
                          ResponsiveTypography.body1(context),
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: AppTheme.spacingL),
                _buildHeader(),
                const SizedBox(height: AppTheme.spacingXL),
                _buildEnableSection(),
                const SizedBox(height: AppTheme.spacingXL),
                _buildTimeRemindersSection(),
                const SizedBox(height: AppTheme.spacingXL),
                _buildGoalRemindersSection(),
                const SizedBox(height: AppTheme.spacingXL),
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Study Reminders',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: Colors.white,
          ).copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          'Set up personalized reminders to help you stay on track with your studies',
          style: glassTextStyle(
            ResponsiveTypography.body1(context),
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }

  Widget _buildEnableSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enable Reminders',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            SwitchListTile(
              title: const Text('Study Reminders'),
              subtitle:
                  const Text('Receive notifications to remind you to study'),
              value: _isEnabled,
              onChanged: (value) {
                setState(() {
                  _isEnabled = value;
                });
              },
              thumbColor: const WidgetStatePropertyAll(AppTheme.primaryColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRemindersSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daily Reminders',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            SwitchListTile(
              title: const Text('Morning Reminder'),
              subtitle:
                  Text('Remind me to study at ${_morningTime.format(context)}'),
              value: _morningReminder,
              onChanged: _isEnabled
                  ? (value) {
                      setState(() {
                        _morningReminder = value;
                      });
                    }
                  : null,
              thumbColor: const WidgetStatePropertyAll(AppTheme.primaryColor),
              secondary: IconButton(
                icon: const Icon(Icons.access_time),
                onPressed: _isEnabled ? _selectMorningTime : null,
              ),
            ),
            SwitchListTile(
              title: const Text('Evening Reminder'),
              subtitle:
                  Text('Remind me to study at ${_eveningTime.format(context)}'),
              value: _eveningReminder,
              onChanged: _isEnabled
                  ? (value) {
                      setState(() {
                        _eveningReminder = value;
                      });
                    }
                  : null,
              thumbColor: const WidgetStatePropertyAll(AppTheme.primaryColor),
              secondary: IconButton(
                icon: const Icon(Icons.access_time),
                onPressed: _isEnabled ? _selectEveningTime : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalRemindersSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Goal Reminders',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            SwitchListTile(
              title: const Text('Weekly Goal Reminder'),
              subtitle: const Text('Remind me about my weekly study goals'),
              value: _weeklyGoalReminder,
              onChanged: _isEnabled
                  ? (value) {
                      setState(() {
                        _weeklyGoalReminder = value;
                      });
                    }
                  : null,
              thumbColor: const WidgetStatePropertyAll(AppTheme.primaryColor),
            ),
            SwitchListTile(
              title: const Text('Streak Reminder'),
              subtitle: const Text('Remind me to maintain my study streak'),
              value: _streakReminder,
              onChanged: _isEnabled
                  ? (value) {
                      setState(() {
                        _streakReminder = value;
                      });
                    }
                  : null,
              thumbColor: const WidgetStatePropertyAll(AppTheme.primaryColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: LoadingButton(
            onPressed: _isLoading ? null : _saveSettings,
            isLoading: _isLoading,
            text: 'Save Settings',
            backgroundColor: AppTheme.primaryColor,
            // Width handled by SizedBox
          ),
        ),
        const SizedBox(height: AppTheme.spacingM),
        OutlinedButton(
          onPressed: _testReminder,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryColor,
            side: const BorderSide(color: AppTheme.primaryColor),
            minimumSize: const Size(double.infinity, 48),
          ),
          child: const Text('Test Reminder'),
        ),
      ],
    );
  }

  Future<void> _selectMorningTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _morningTime,
    );
    if (picked != null) {
      setState(() {
        _morningTime = picked;
      });
    }
  }

  Future<void> _selectEveningTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _eveningTime,
    );
    if (picked != null) {
      setState(() {
        _eveningTime = picked;
      });
    }
  }

  Future<void> _saveSettings() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Save settings to SharedPreferences
      // This would typically save to local storage

      // Schedule notifications
      if (_isEnabled) {
        await _scheduleNotifications();
      } else {
        await _cancelAllNotifications();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Study reminders updated successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _scheduleNotifications() async {
    // Schedule morning reminder
    if (_morningReminder) {
      await _scheduleDailyNotification(
        id: 1,
        title: 'Good Morning! 🌅',
        body: 'Time to start your daily study session',
        hour: _morningTime.hour,
        minute: _morningTime.minute,
      );
    }

    // Schedule evening reminder
    if (_eveningReminder) {
      await _scheduleDailyNotification(
        id: 2,
        title: 'Evening Study Time 📚',
        body: 'Don\'t forget to complete your study goals for today',
        hour: _eveningTime.hour,
        minute: _eveningTime.minute,
      );
    }

    // Schedule weekly goal reminder (Sundays at 9 AM)
    if (_weeklyGoalReminder) {
      await _scheduleWeeklyNotification(
        id: 3,
        title: 'Weekly Goals 📊',
        body: 'Check your progress and set new goals for this week',
        weekday: DateTime.sunday,
        hour: 9,
        minute: 0,
      );
    }
  }

  Future<void> _scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'study_reminders',
      'Study Reminders',
      channelDescription: 'Daily study reminders',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      _nextInstanceOfTime(hour, minute),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _scheduleWeeklyNotification({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'study_reminders',
      'Study Reminders',
      channelDescription: 'Weekly study reminders',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      _nextInstanceOfWeekday(weekday, hour, minute),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> _cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  Future<void> _testReminder() async {
    const androidDetails = AndroidNotificationDetails(
      'test_reminder',
      'Test Reminder',
      channelDescription: 'Test notification',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      999,
      'Test Reminder 🔔',
      'This is a test notification for your study reminders',
      details,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification sent!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    }
  }

  // Helper methods for scheduling
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  tz.TZDateTime _nextInstanceOfWeekday(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    while (scheduledDate.weekday != weekday) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 7));
    }
    return scheduledDate;
  }
}
