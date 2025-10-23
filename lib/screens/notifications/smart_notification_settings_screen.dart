// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/smart_notification_service.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class SmartNotificationSettingsScreen extends StatefulWidget {
  const SmartNotificationSettingsScreen({super.key});

  @override
  State<SmartNotificationSettingsScreen> createState() =>
      _SmartNotificationSettingsScreenState();
}

class _SmartNotificationSettingsScreenState
    extends State<SmartNotificationSettingsScreen> {
  final SmartNotificationService _notificationService =
      SmartNotificationService();

  bool _studyReminders = true;
  bool _battleInvites = true;
  bool _achievementNotifications = true;
  bool _dailyGoals = true;
  bool _streakReminders = true;

  String _notificationFrequency = 'smart';
  String _quietHoursStart = '22:00';
  String _quietHoursEnd = '08:00';

  Map<String, dynamic> _notificationStats = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadNotificationStats();
  }

  Future<void> _loadSettings() async {
    try {
      // Load settings from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _studyReminders = prefs.getBool('study_reminders') ?? true;
        _battleInvites = prefs.getBool('battle_invites') ?? true;
        _achievementNotifications =
            prefs.getBool('achievement_notifications') ?? true;
        _dailyGoals = prefs.getBool('daily_goals') ?? true;
        _streakReminders = prefs.getBool('streak_reminders') ?? true;
        _notificationFrequency =
            prefs.getString('notification_frequency') ?? 'smart';
        _quietHoursStart = prefs.getString('quiet_hours_start') ?? '22:00';
        _quietHoursEnd = prefs.getString('quiet_hours_end') ?? '08:00';
      });
    } catch (e) {
      Logger.error('Error loading notification settings: $e');
    }
  }

  Future<void> _loadNotificationStats() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        final stats = await _notificationService
            .getNotificationStats(authProvider.user!.id);
        setState(() => _notificationStats = stats);
      }
    } catch (e) {
      Logger.error('Error loading notification stats: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Smart Notifications',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadNotificationStats,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Notification Statistics
              AnimatedListCard(
                index: 0,
                child: _buildNotificationStats(),
              ),

              const SizedBox(height: 24),

              // Notification Types
              AnimatedListCard(
                index: 1,
                child: _buildNotificationTypes(),
              ),

              const SizedBox(height: 24),

              // Smart Features
              AnimatedListCard(
                index: 2,
                child: _buildSmartFeatures(),
              ),

              const SizedBox(height: 24),

              // Quiet Hours
              AnimatedListCard(
                index: 3,
                child: _buildQuietHours(),
              ),

              const SizedBox(height: 24),

              // Test Notifications
              AnimatedListCard(
                index: 4,
                child: _buildTestNotifications(),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationStats() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Notification Statistics',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const Center(child: CircularProgressIndicator(color: Colors.white))
        else if (_notificationStats.isEmpty)
          Text(
            'No statistics available',
            style: glassTextStyle(
              Theme.of(context).textTheme.bodyMedium!,
              color: Colors.white70,
            ),
          )
        else
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Sent This Week',
                      '${_notificationStats['lastWeek']}',
                      Icons.send,
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'Open Rate',
                      '${_notificationStats['openRate']}%',
                      Icons.touch_app,
                      Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Total Sent',
                      '${_notificationStats['totalSent']}',
                      Icons.notifications,
                      Colors.orange,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'Total Opened',
                      '${_notificationStats['totalOpened']}',
                      Icons.visibility,
                      Colors.purple,
                    ),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: glassTextStyle(
              Theme.of(context).textTheme.headlineSmall!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              color: Colors.white,
            ),
          ),
          Text(
            title,
            style: glassTextStyle(
              Theme.of(context).textTheme.bodySmall!,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationTypes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Notification Types',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        _buildNotificationToggle(
          'Study Reminders',
          'Get reminded to study based on your patterns',
          Icons.schedule,
          _studyReminders,
          (value) => _updateSetting('study_reminders', value),
        ),
        _buildNotificationToggle(
          'Battle Invites',
          'Notifications when someone challenges you',
          Icons.sports_esports,
          _battleInvites,
          (value) => _updateSetting('battle_invites', value),
        ),
        _buildNotificationToggle(
          'Achievements',
          'Celebrate when you unlock achievements',
          Icons.emoji_events,
          _achievementNotifications,
          (value) => _updateSetting('achievement_notifications', value),
        ),
        _buildNotificationToggle(
          'Daily Goals',
          'Progress updates on your daily study goals',
          Icons.flag,
          _dailyGoals,
          (value) => _updateSetting('daily_goals', value),
        ),
        _buildNotificationToggle(
          'Streak Reminders',
          'Motivation to maintain your study streak',
          Icons.local_fire_department,
          _streakReminders,
          (value) => _updateSetting('streak_reminders', value),
        ),
      ],
    );
  }

  Widget _buildNotificationToggle(String title, String description,
      IconData icon, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: glassTextStyle(
                    Theme.of(context).textTheme.titleMedium!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    color: Colors.white,
                  ),
                ),
                Text(
                  description,
                  style: glassTextStyle(
                    Theme.of(context).textTheme.bodySmall!,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartFeatures() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Smart Features',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        _buildFrequencySelector(),
        const SizedBox(height: 16),
        _buildSmartInsights(),
      ],
    );
  }

  Widget _buildFrequencySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Notification Frequency',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _notificationFrequency,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          dropdownColor: Colors.black87,
          style: const TextStyle(color: Colors.white),
          items: const [
            DropdownMenuItem(
              value: 'minimal',
              child: Text('Minimal - Only important notifications'),
            ),
            DropdownMenuItem(
              value: 'smart',
              child: Text('Smart - AI-optimized timing'),
            ),
            DropdownMenuItem(
              value: 'frequent',
              child: Text('Frequent - All notifications'),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              _updateSetting('notification_frequency', value);
            }
          },
        ),
      ],
    );
  }

  Widget _buildSmartInsights() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.psychology,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Smart Insights',
                style: glassTextStyle(
                  Theme.of(context).textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Our AI analyzes your study patterns to send notifications at optimal times when you\'re most likely to engage.',
            style: glassTextStyle(
              Theme.of(context).textTheme.bodySmall!,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuietHours() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quiet Hours',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Set times when you don\'t want to receive notifications',
          style: glassTextStyle(
            Theme.of(context).textTheme.bodyMedium!,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildTimeSelector(
                'Start Time',
                _quietHoursStart,
                (time) => _updateSetting('quiet_hours_start', time),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildTimeSelector(
                'End Time',
                _quietHoursEnd,
                (time) => _updateSetting('quiet_hours_end', time),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTimeSelector(
      String label, String value, Function(String) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: glassTextStyle(
            Theme.of(context).textTheme.titleMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _selectTime(label, value, onChanged),
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: Row(
              children: [
                const Icon(Icons.access_time, size: 20, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  value,
                  style: glassTextStyle(
                    Theme.of(context).textTheme.titleMedium!,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.arrow_drop_down, color: Colors.white),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTestNotifications() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Test Notifications',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Send test notifications to verify your settings',
          style: glassTextStyle(
            Theme.of(context).textTheme.bodyMedium!,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildTestButton(
                'Study Reminder', Icons.schedule, () => _testStudyReminder()),
            _buildTestButton('Battle Invite', Icons.sports_esports,
                () => _testBattleInvite()),
            _buildTestButton(
                'Achievement', Icons.emoji_events, () => _testAchievement()),
            _buildTestButton('Daily Goal', Icons.flag, () => _testDailyGoal()),
            _buildTestButton('Streak Reminder', Icons.local_fire_department,
                () => _testStreakReminder()),
          ],
        ),
      ],
    );
  }

  Widget _buildTestButton(String label, IconData icon, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  Future<void> _selectTime(
      String label, String currentValue, Function(String) onChanged) async {
    final time = TimeOfDay(
      hour: int.parse(currentValue.split(':')[0]),
      minute: int.parse(currentValue.split(':')[1]),
    );

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: time,
    );

    if (selectedTime != null) {
      final timeString =
          '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';
      onChanged(timeString);
    }
  }

  Future<void> _updateSetting(String key, dynamic value) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
      }

      // Update local state
      setState(() {
        switch (key) {
          case 'study_reminders':
            _studyReminders = value;
            break;
          case 'battle_invites':
            _battleInvites = value;
            break;
          case 'achievement_notifications':
            _achievementNotifications = value;
            break;
          case 'daily_goals':
            _dailyGoals = value;
            break;
          case 'streak_reminders':
            _streakReminders = value;
            break;
          case 'notification_frequency':
            _notificationFrequency = value;
            break;
          case 'quiet_hours_start':
            _quietHoursStart = value;
            break;
          case 'quiet_hours_end':
            _quietHoursEnd = value;
            break;
        }
      });

      // Update notification service preferences
      await _notificationService.updateUserPreferences({key: value});

      _showSuccessSnackBar('Settings updated successfully');
    } catch (e) {
      Logger.error('Error updating setting: $e');
      _showErrorSnackBar('Failed to update settings');
    }
  }

  void _testStudyReminder() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _notificationService.sendStudyReminder(
          authProvider.user!.id,
          {'subject': 'Mathematics', 'timeLeft': 0},
        );
        _showSuccessSnackBar('Test study reminder sent!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to send test notification');
    }
  }

  void _testBattleInvite() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _notificationService.sendBattleInviteNotification(
          authProvider.user!.id,
          'test_battle_123',
          'Test Opponent',
        );
        _showSuccessSnackBar('Test battle invite sent!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to send test notification');
    }
  }

  void _testAchievement() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _notificationService.sendAchievementNotification(
          authProvider.user!.id,
          'test_achievement_123',
          'Test Achievement',
        );
        _showSuccessSnackBar('Test achievement notification sent!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to send test notification');
    }
  }

  void _testDailyGoal() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _notificationService.sendDailyGoalNotification(
          authProvider.user!.id,
          75,
          100,
        );
        _showSuccessSnackBar('Test daily goal notification sent!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to send test notification');
    }
  }

  void _testStreakReminder() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await _notificationService.sendStreakReminder(
          authProvider.user!.id,
          5,
        );
        _showSuccessSnackBar('Test streak reminder sent!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to send test notification');
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
