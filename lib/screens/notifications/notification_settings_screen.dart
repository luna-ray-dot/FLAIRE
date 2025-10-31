// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../providers/notification_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/loading/loading_widgets.dart';
import 'smart_notification_settings_screen.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _studyReminders = true;
  bool _dailyContent = true;
  bool _weeklyExams = true;
  bool _streakReminders = true;
  int _reminderMinutes = 5;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final provider = Provider.of<NotificationProvider>(context, listen: false);
    await provider.loadNotifications();
    if (!mounted) return;
    setState(() {
      _studyReminders = true;
      _dailyContent = true;
      _weeklyExams = true;
      _streakReminders = true;
      _reminderMinutes = 5;
    });
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);
    try {
      final provider =
          Provider.of<NotificationProvider>(context, listen: false);
      provider.toggleNotifications(
          _studyReminders || _dailyContent || _weeklyExams || _streakReminders);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Notification settings saved successfully!'),
            backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Notification Settings',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        )
            .animate()
            .fadeIn(duration: 600.ms)
            .slideX(begin: -0.3, end: 0, duration: 600.ms),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.smart_toy),
            tooltip: 'Smart Notifications',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const SmartNotificationSettingsScreen()),
              );
            },
          ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: LoadingWidgets.mainLoader(size: 20, context: context),
            )
          else
            TextButton(
              onPressed: _saveSettings,
              child: const Text('Save'),
            )
                .animate()
                .fadeIn(duration: 600.ms, delay: 200.ms)
                .slideX(begin: 0.3, end: 0, duration: 600.ms, delay: 200.ms),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Consumer<NotificationProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading && !_isLoading) {
              return LoadingWidgets.mainLoader(
                  message: 'Loading settings...', context: context);
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  AnimatedListCard(
                    index: 0,
                    child: GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.notifications_active,
                                color: Colors.white,
                                size: 32,
                              )
                                  .animate()
                                  .scale(
                                      duration: 600.ms,
                                      curve: Curves.elasticOut)
                                  .fadeIn(duration: 400.ms),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Smart Study Reminders',
                                      style: glassTextStyle(
                                        Theme.of(context).textTheme.titleLarge,
                                        color: Colors.white,
                                      ).copyWith(fontWeight: FontWeight.bold),
                                    )
                                        .animate()
                                        .fadeIn(duration: 600.ms, delay: 200.ms)
                                        .slideX(
                                            begin: -0.3,
                                            end: 0,
                                            duration: 600.ms,
                                            delay: 200.ms),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Get notified when it\'s time to study based on your AI-generated timetable',
                                      style: glassTextStyle(
                                        Theme.of(context).textTheme.bodyMedium,
                                        color: Colors.white,
                                      ).copyWith(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Notification Types
                  Text(
                    'Notification Types',
                    style: glassTextStyle(
                      Theme.of(context).textTheme.titleLarge,
                      color: Colors.white,
                    ).copyWith(fontWeight: FontWeight.bold),
                  ).animate().fadeIn(duration: 600.ms, delay: 300.ms).slideY(
                      begin: 0.3, end: 0, duration: 600.ms, delay: 300.ms),
                  const SizedBox(height: 16),

                  // Study Reminders
                  AnimatedListCard(
                    index: 1,
                    child: _buildNotificationCard(
                      title: 'Study Reminders',
                      description:
                          'Get notified when it\'s time to study based on your timetable',
                      icon: Icons.schedule,
                      enabled: _studyReminders,
                      onChanged: (value) =>
                          setState(() => _studyReminders = value),
                    ),
                  ),

                  // Daily Content
                  AnimatedListCard(
                    index: 2,
                    child: _buildNotificationCard(
                      title: 'Daily Content',
                      description: 'Notifications for new daily study content',
                      icon: Icons.today,
                      enabled: _dailyContent,
                      onChanged: (value) =>
                          setState(() => _dailyContent = value),
                    ),
                  ),

                  // Weekly Exams
                  AnimatedListCard(
                    index: 3,
                    child: _buildNotificationCard(
                      title: 'Weekly Exams',
                      description: 'Reminders for scheduled weekly exams',
                      icon: Icons.quiz,
                      enabled: _weeklyExams,
                      onChanged: (value) =>
                          setState(() => _weeklyExams = value),
                    ),
                  ),

                  // Streak Reminders
                  AnimatedListCard(
                    index: 4,
                    child: _buildNotificationCard(
                      title: 'Streak Reminders',
                      description:
                          'Motivational reminders to maintain your study streak',
                      icon: Icons.local_fire_department,
                      enabled: _streakReminders,
                      onChanged: (value) =>
                          setState(() => _streakReminders = value),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Advanced Settings
                  Text(
                    'Advanced Settings',
                    style: glassTextStyle(
                      Theme.of(context).textTheme.titleLarge,
                      color: Colors.white,
                    ).copyWith(fontWeight: FontWeight.bold),
                  ).animate().fadeIn(duration: 600.ms, delay: 500.ms).slideY(
                      begin: 0.3, end: 0, duration: 600.ms, delay: 500.ms),
                  const SizedBox(height: 16),

                  // Reminder Time
                  AnimatedListCard(
                    index: 5,
                    child: GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.timer, color: Colors.white),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Reminder Time',
                                      style: glassTextStyle(
                                        Theme.of(context).textTheme.titleMedium,
                                        color: Colors.white,
                                      ).copyWith(fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      'How many minutes before study time to send reminder',
                                      style: glassTextStyle(
                                        Theme.of(context).textTheme.bodySmall,
                                        color: Colors.white,
                                      ).copyWith(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: Colors.white,
                                    inactiveTrackColor:
                                        Colors.white.withValues(alpha: 0.3),
                                    thumbColor: Colors.white,
                                    overlayColor:
                                        Colors.white.withValues(alpha: 0.2),
                                  ),
                                  child: Slider(
                                    value: _reminderMinutes.toDouble(),
                                    min: 1,
                                    max: 60,
                                    divisions: 59,
                                    label: '$_reminderMinutes minutes',
                                    onChanged: (value) => setState(
                                        () => _reminderMinutes = value.round()),
                                  ),
                                ),
                              ),
                              Container(
                                width: 60,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$_reminderMinutes min',
                                  textAlign: TextAlign.center,
                                  style: glassTextStyle(
                                    Theme.of(context).textTheme.bodyMedium,
                                    color: Colors.white,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Scheduled Notifications (based on provider.notifications)
                  if (provider.notifications.isNotEmpty) ...[
                    Text(
                      'Scheduled Notifications',
                      style: glassTextStyle(
                        Theme.of(context).textTheme.titleLarge,
                        color: Colors.white,
                      ).copyWith(fontWeight: FontWeight.bold),
                    ).animate().fadeIn(duration: 600.ms, delay: 600.ms).slideY(
                        begin: 0.3, end: 0, duration: 600.ms, delay: 600.ms),
                    const SizedBox(height: 16),
                    _buildScheduledNotificationsList(provider),
                  ],

                  const SizedBox(height: 24),

                  // Actions - FIXED OVERFLOW
                  AnimatedListCard(
                    index: 6,
                    child: Row(
                      children: [
                        Expanded(
                          child: GlassButton(
                            onPressed: _showTestNotification,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.notifications,
                                    color: Colors.white, size: 20),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Test Notification',
                                    style: glassTextStyle(
                                      Theme.of(context).textTheme.bodyMedium,
                                      color: Colors.white,
                                    ).copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 600.ms, delay: 700.ms)
                            .slideX(
                                begin: -0.3,
                                end: 0,
                                duration: 600.ms,
                                delay: 700.ms),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GlassButton(
                            onPressed: () => _clearAllNotifications(provider),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.clear_all,
                                    color: Colors.white, size: 20),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Clear All',
                                    style: glassTextStyle(
                                      Theme.of(context).textTheme.bodyMedium,
                                      color: Colors.white,
                                    ).copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                            .animate()
                            .fadeIn(duration: 600.ms, delay: 800.ms)
                            .slideX(
                                begin: 0.3,
                                end: 0,
                                duration: 600.ms,
                                delay: 800.ms),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32), // Extra space at bottom
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildNotificationCard({
    required String title,
    required String description,
    required IconData icon,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: SwitchListTile(
        title: Row(
          children: [
            Icon(icon, color: Colors.white)
                .animate()
                .scale(duration: 300.ms, curve: Curves.elasticOut)
                .fadeIn(duration: 200.ms),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: glassTextStyle(
                      Theme.of(context).textTheme.titleMedium,
                      color: Colors.white,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ).animate().fadeIn(duration: 400.ms, delay: 100.ms).slideX(
                      begin: -0.2, end: 0, duration: 400.ms, delay: 100.ms),
                  Text(
                    description,
                    style: glassTextStyle(
                      Theme.of(context).textTheme.bodySmall,
                      color: Colors.white,
                    ).copyWith(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ).animate().fadeIn(duration: 400.ms, delay: 200.ms).slideX(
                      begin: -0.2, end: 0, duration: 400.ms, delay: 200.ms),
                ],
              ),
            ),
          ],
        ),
        value: enabled,
        onChanged: onChanged,
        thumbColor: const WidgetStatePropertyAll(Colors.white),
      ),
    );
  }

  Widget _buildScheduledNotificationsList(NotificationProvider provider) {
    return GlassCard(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Upcoming Notifications',
                  style: glassTextStyle(
                    Theme.of(context).textTheme.titleMedium,
                    color: Colors.white,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${provider.notifications.length} scheduled',
                  style: glassTextStyle(
                    Theme.of(context).textTheme.bodySmall,
                    color: Colors.white,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (provider.notifications.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No notifications scheduled',
                textAlign: TextAlign.center,
                style: glassTextStyle(
                  Theme.of(context).textTheme.bodyMedium,
                  color: Colors.white,
                ).copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            )
          else
            ...provider.notifications.take(5).map((notification) => ListTile(
                  leading: Icon(_getNotificationIcon(notification['payload']),
                      color: Colors.white, size: 24),
                  title: Text(
                    notification['title'] ?? 'Untitled',
                    style: glassTextStyle(
                      Theme.of(context).textTheme.bodyMedium,
                      color: Colors.white,
                    ).copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    notification['body'] ?? '',
                    style: glassTextStyle(
                      Theme.of(context).textTheme.bodySmall,
                      color: Colors.white,
                    ).copyWith(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  trailing: null,
                )),
          if (provider.notifications.length > 5)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'And ${provider.notifications.length - 5} more...',
                textAlign: TextAlign.center,
                style: glassTextStyle(
                  Theme.of(context).textTheme.bodySmall,
                  color: Colors.white,
                ).copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _getNotificationIcon(String? payload) {
    if (payload == null) return Icons.notifications;
    final p = payload.toLowerCase();
    if (p.contains('course') || p.contains('study')) return Icons.school;
    if (p.contains('exam')) return Icons.quiz;
    if (p.contains('streak')) return Icons.local_fire_department;
    if (p.contains('daily_content')) return Icons.today;
    return Icons.notifications;
  }

  Future<void> _showTestNotification() async {
    final provider = Provider.of<NotificationProvider>(context, listen: false);

    try {
      // Send a real test notification
      await provider.showTestNotification(
        title: 'Test Notification',
        body:
            'This is a test notification from FLAIRE! Your notifications are working correctly. 🎉',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification sent successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send test notification: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _clearAllNotifications(NotificationProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Notifications'),
        content: const Text(
            'Are you sure you want to clear all scheduled notifications?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Clear All')),
        ],
      ),
    );

    if (confirmed ?? false) {
      await provider.clearAllNotifications();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('All notifications cleared'),
            backgroundColor: Colors.orange),
      );
    }
  }
}
