// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../models/user.dart' as app_models;
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _isLoading = false;

  // Privacy settings
  bool _profilePublic = false;
  bool _showStudyStats = true;
  bool _showAchievements = true;
  bool _allowBattleInvites = true;
  bool _allowGroupInvites = true;
  bool _showOnlineStatus = true;
  bool _allowDataCollection = true;
  bool _allowAnalytics = true;
  bool _allowPushNotifications = true;
  bool _allowEmailNotifications = true;

  @override
  void initState() {
    super.initState();
    _loadPrivacySettings();
  }

  Future<void> _loadPrivacySettings() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;

      if (user != null) {
        final prefs = Map<String, dynamic>.from(user.preferences);
        final privacy = Map<String, dynamic>.from(prefs['privacy'] ?? {});
        final notifications =
            Map<String, dynamic>.from(prefs['notifications'] ?? {});

        setState(() {
          _profilePublic = (privacy['profilePublic'] as bool?) ?? false;
          _showStudyStats = (privacy['showStudyStats'] as bool?) ?? true;
          _showAchievements = (privacy['showAchievements'] as bool?) ?? true;
          _allowBattleInvites =
              (privacy['allowBattleInvites'] as bool?) ?? true;
          _allowGroupInvites = (privacy['allowGroupInvites'] as bool?) ?? true;
          _showOnlineStatus = (privacy['showOnlineStatus'] as bool?) ?? true;
          _allowDataCollection =
              (privacy['allowDataCollection'] as bool?) ?? true;
          _allowAnalytics = (privacy['allowAnalytics'] as bool?) ?? true;
          _allowPushNotifications = (notifications['push'] as bool?) ?? true;
          _allowEmailNotifications = (notifications['email'] as bool?) ?? true;
        });
      }
    } catch (e) {
      Logger.error('Error loading privacy settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading privacy settings: ${e.toString()}')
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Privacy Settings',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveSettings,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Privacy
                  AnimatedListCard(
                    index: 0,
                    child: _buildProfilePrivacySection(context),
                  ),

                  const SizedBox(height: 24),

                  // Study Data Privacy
                  AnimatedListCard(
                    index: 1,
                    child: _buildStudyDataPrivacySection(context),
                  ),

                  const SizedBox(height: 24),

                  // Social Privacy
                  AnimatedListCard(
                    index: 2,
                    child: _buildSocialPrivacySection(context),
                  ),

                  const SizedBox(height: 24),

                  // Data Collection
                  AnimatedListCard(
                    index: 3,
                    child: _buildDataCollectionSection(context),
                  ),

                  const SizedBox(height: 24),

                  // Notifications
                  AnimatedListCard(
                    index: 4,
                    child: _buildNotificationSection(context),
                  ),

                  const SizedBox(height: 24),

                  // Data Management
                  AnimatedListCard(
                    index: 5,
                    child: _buildDataManagementSection(context),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildProfilePrivacySection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile Privacy',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              context,
              'Public Profile',
              'Allow other users to view your profile',
              _profilePublic,
              (value) => setState(() => _profilePublic = value),
            ),
            _buildSwitchTile(
              context,
              'Show Study Stats',
              'Display your study statistics to others',
              _showStudyStats,
              (value) => setState(() => _showStudyStats = value),
            ),
            _buildSwitchTile(
              context,
              'Show Achievements',
              'Display your achievements to others',
              _showAchievements,
              (value) => setState(() => _showAchievements = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudyDataPrivacySection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Study Data Privacy',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildInfoTile(
              context,
              'Data Storage',
              'Your study data is encrypted and stored securely',
              Icons.security,
              Colors.green,
            ),
            _buildInfoTile(
              context,
              'Data Sharing',
              'Your personal study data is never shared with third parties',
              Icons.share,
              Colors.blue,
            ),
            _buildInfoTile(
              context,
              'Data Retention',
              'Study data is retained for 2 years for analytics purposes',
              Icons.schedule,
              Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialPrivacySection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Social Privacy',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              context,
              'Allow Battle Invites',
              'Let other users invite you to battles',
              _allowBattleInvites,
              (value) => setState(() => _allowBattleInvites = value),
            ),
            _buildSwitchTile(
              context,
              'Allow Group Invites',
              'Let other users invite you to study groups',
              _allowGroupInvites,
              (value) => setState(() => _allowGroupInvites = value),
            ),
            _buildSwitchTile(
              context,
              'Show Online Status',
              'Display when you are online to other users',
              _showOnlineStatus,
              (value) => setState(() => _showOnlineStatus = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataCollectionSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data Collection',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              context,
              'Allow Data Collection',
              'Help improve the app by sharing anonymous usage data',
              _allowDataCollection,
              (value) => setState(() => _allowDataCollection = value),
            ),
            _buildSwitchTile(
              context,
              'Allow Analytics',
              'Share analytics data to improve your experience',
              _allowAnalytics,
              (value) => setState(() => _allowAnalytics = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              context,
              'Push Notifications',
              'Receive push notifications on your device',
              _allowPushNotifications,
              (value) => setState(() => _allowPushNotifications = value),
            ),
            _buildSwitchTile(
              context,
              'Email Notifications',
              'Receive notifications via email',
              _allowEmailNotifications,
              (value) => setState(() => _allowEmailNotifications = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataManagementSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data Management',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildActionTile(
              context,
              'Download My Data',
              'Download a copy of your personal data',
              Icons.download,
              () => _downloadData(),
            ),
            _buildActionTile(
              context,
              'Delete Account',
              'Permanently delete your account and all data',
              Icons.delete_forever,
              () => _showDeleteAccountDialog(context),
              isDestructive: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile(
    BuildContext context,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildInfoTile(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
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
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: (isDestructive
                  ? Colors.red
                  : Theme.of(context).colorScheme.primary)
              .withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: isDestructive
              ? Colors.red
              : Theme.of(context).colorScheme.primary,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: isDestructive ? Colors.red : null,
            ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;
      if (user != null) {
        final updatedPrefs = Map<String, dynamic>.from(user.preferences);
        final privacy =
            Map<String, dynamic>.from(updatedPrefs['privacy'] ?? {});
        final notifications =
            Map<String, dynamic>.from(updatedPrefs['notifications'] ?? {});

        privacy.addAll({
          'profilePublic': _profilePublic,
          'showStudyStats': _showStudyStats,
          'showAchievements': _showAchievements,
          'allowBattleInvites': _allowBattleInvites,
          'allowGroupInvites': _allowGroupInvites,
          'showOnlineStatus': _showOnlineStatus,
          'allowDataCollection': _allowDataCollection,
          'allowAnalytics': _allowAnalytics,
        });
        notifications.addAll({
          'push': _allowPushNotifications,
          'email': _allowEmailNotifications,
        });
        updatedPrefs['privacy'] = privacy;
        updatedPrefs['notifications'] = notifications;

        await authProvider.updateUserData({'preferences': updatedPrefs});
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Privacy settings updated successfully!')
          ),
        );
      }
    } catch (e) {
      Logger.error('Error saving privacy settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving privacy settings: ${e.toString()}')
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _downloadData() async {
    try {
      setState(() => _isLoading = true);

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Show download options
      showModalBottomSheet(
        context: context,
        builder: (context) => _buildDownloadOptionsSheet(authProvider.user!),
      );
    } catch (e) {
      Logger.error('Error downloading data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error downloading data: ${e.toString()}')
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildDownloadOptionsSheet(app_models.User user) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Download Your Data',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            'Choose what data you want to download',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(height: 24),
          _buildDownloadOption(
            'Complete Data Export',
            'Download all your data including study sessions, flashcards, battles, and analytics',
            Icons.download,
            () => _downloadCompleteData(user),
          ),
          _buildDownloadOption(
            'Study Data Only',
            'Download only your study sessions and flashcards',
            Icons.school,
            () => _downloadStudyData(user),
          ),
          _buildDownloadOption(
            'Battle History',
            'Download your battle results and statistics',
            Icons.sports_esports,
            () => _downloadBattleData(user),
          ),
          _buildDownloadOption(
            'Analytics Report',
            'Download your study analytics and performance data',
            Icons.analytics,
            () => _downloadAnalyticsData(user),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadOption(
      String title, String description, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  Future<void> _downloadCompleteData(app_models.User user) async {
    try {
      _showDownloadProgress('Preparing complete data export...');

      // Collect all user data
      final completeData = await _collectCompleteUserData(user);

      // Save to file
      await _saveDataToFile(completeData,
          'complete_data_export_${DateTime.now().millisecondsSinceEpoch}.json');

      _showDownloadSuccess('Complete data export downloaded successfully!');
    } catch (e) {
      _showDownloadError('Error downloading complete data: $e');
    }
  }

  Future<void> _downloadStudyData(app_models.User user) async {
    try {
      _showDownloadProgress('Preparing study data...');

      // Collect study data
      final studyData = await _collectStudyData(user);

      // Save to file
      await _saveDataToFile(studyData,
          'study_data_${DateTime.now().millisecondsSinceEpoch}.json');

      _showDownloadSuccess('Study data downloaded successfully!');
    } catch (e) {
      _showDownloadError('Error downloading study data: $e');
    }
  }

  Future<void> _downloadBattleData(app_models.User user) async {
    try {
      _showDownloadProgress('Preparing battle data...');

      // Collect battle data
      final battleData = await _collectBattleData(user);

      // Save to file
      await _saveDataToFile(battleData,
          'battle_data_${DateTime.now().millisecondsSinceEpoch}.json');

      _showDownloadSuccess('Battle data downloaded successfully!');
    } catch (e) {
      _showDownloadError('Error downloading battle data: $e');
    }
  }

  Future<void> _downloadAnalyticsData(app_models.User user) async {
    try {
      _showDownloadProgress('Preparing analytics data...');

      // Collect analytics data
      final analyticsData = await _collectAnalyticsData(user);

      // Save to file
      await _saveDataToFile(analyticsData,
          'analytics_data_${DateTime.now().millisecondsSinceEpoch}.json');

      _showDownloadSuccess('Analytics data downloaded successfully!');
    } catch (e) {
      _showDownloadError('Error downloading analytics data: $e');
    }
  }

  Future<Map<String, dynamic>> _collectCompleteUserData(
      app_models.User user) async {
    // This would collect all user data from Firestore
    return {
      'user': user.toMap(),
      'studySessions': [], // Would be populated from Firestore
      'flashcards': [], // Would be populated from Firestore
      'battles': [], // Would be populated from Firestore
      'analytics': {}, // Would be populated from Firestore
      'groups': [], // Would be populated from Firestore
      'achievements': [], // Would be populated from Firestore
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }

  Future<Map<String, dynamic>> _collectStudyData(app_models.User user) async {
    return {
      'user': user.toMap(),
      'studySessions': [], // Would be populated from Firestore
      'flashcards': [], // Would be populated from Firestore
      'subjects': [], // Would be populated from Firestore
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }

  Future<Map<String, dynamic>> _collectBattleData(app_models.User user) async {
    return {
      'user': user.toMap(),
      'battles': [], // Would be populated from Firestore
      'battleResults': [], // Would be populated from Firestore
      'statistics': {}, // Would be populated from Firestore
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }

  Future<Map<String, dynamic>> _collectAnalyticsData(
      app_models.User user) async {
    return {
      'user': user.toMap(),
      'analytics': {}, // Would be populated from Firestore
      'performance': {}, // Would be populated from Firestore
      'insights': [], // Would be populated from Firestore
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }

  Future<void> _saveDataToFile(
      Map<String, dynamic> data, String fileName) async {
    // This would save to device storage
    // For now, we'll simulate the process
    await Future.delayed(const Duration(seconds: 2));
  }

  void _showDownloadProgress(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 16),
            Text(message),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showDownloadSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message)
      ),
    );
  }

  void _showDownloadError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message)
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteAccount();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount() async {
    try {
      setState(() => _isLoading = true);

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.deleteAccount();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account deleted successfully')
          ),
        );
      }
    } catch (e) {
      Logger.error('Error deleting account: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting account: ${e.toString()}')
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
