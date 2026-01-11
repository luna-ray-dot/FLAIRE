// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _isLoading = false;
  bool _isSaving = false;

  // Privacy Settings
  bool _profileVisibility = true;
  bool _showOnlineStatus = true;
  bool _allowFriendRequests = true;
  bool _allowBattleInvites = true;
  bool _allowGroupInvites = true;
  bool _showStudyProgress = true;
  bool _showAchievements = true;
  bool _showBattleHistory = true;
  bool _enableDataCollection = true;
  bool _enableAnalytics = true;
  bool _enableCrashReporting = true;
  bool _enablePersonalizedAds = false;
  bool _enableLocationTracking = false;
  bool _enableBiometricAuth = false;
  bool _enableAutoSync = true;
  bool _enableCloudBackup = true;
  String _dataRetentionPeriod = '1_year';
  bool _enableDataExport = true;
  bool _enableDataDeletion = true;

  final List<String> _dataRetentionOptions = [
    '30_days',
    '6_months',
    '1_year',
    '2_years',
    'indefinite',
  ];

  @override
  void initState() {
    super.initState();
    _loadPrivacySettings();
  }

  Future<void> _loadPrivacySettings() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('user_privacy_settings')
          .doc(authProvider.user!.id)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _profileVisibility = data['profileVisibility'] ?? true;
          _showOnlineStatus = data['showOnlineStatus'] ?? true;
          _allowFriendRequests = data['allowFriendRequests'] ?? true;
          _allowBattleInvites = data['allowBattleInvites'] ?? true;
          _allowGroupInvites = data['allowGroupInvites'] ?? true;
          _showStudyProgress = data['showStudyProgress'] ?? true;
          _showAchievements = data['showAchievements'] ?? true;
          _showBattleHistory = data['showBattleHistory'] ?? true;
          _enableDataCollection = data['enableDataCollection'] ?? true;
          _enableAnalytics = data['enableAnalytics'] ?? true;
          _enableCrashReporting = data['enableCrashReporting'] ?? true;
          _enablePersonalizedAds = data['enablePersonalizedAds'] ?? false;
          _enableLocationTracking = data['enableLocationTracking'] ?? false;
          _enableBiometricAuth = data['enableBiometricAuth'] ?? false;
          _enableAutoSync = data['enableAutoSync'] ?? true;
          _enableCloudBackup = data['enableCloudBackup'] ?? true;
          _dataRetentionPeriod = data['dataRetentionPeriod'] ?? '1_year';
          _enableDataExport = data['enableDataExport'] ?? true;
          _enableDataDeletion = data['enableDataDeletion'] ?? true;
        });
      }
    } catch (e) {
      Logger.error('Error loading privacy settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading privacy settings: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _savePrivacySettings() async {
    setState(() => _isSaving = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      await FirebaseFirestore.instance
          .collection('user_privacy_settings')
          .doc(authProvider.user!.id)
          .set({
        'profileVisibility': _profileVisibility,
        'showOnlineStatus': _showOnlineStatus,
        'allowFriendRequests': _allowFriendRequests,
        'allowBattleInvites': _allowBattleInvites,
        'allowGroupInvites': _allowGroupInvites,
        'showStudyProgress': _showStudyProgress,
        'showAchievements': _showAchievements,
        'showBattleHistory': _showBattleHistory,
        'enableDataCollection': _enableDataCollection,
        'enableAnalytics': _enableAnalytics,
        'enableCrashReporting': _enableCrashReporting,
        'enablePersonalizedAds': _enablePersonalizedAds,
        'enableLocationTracking': _enableLocationTracking,
        'enableBiometricAuth': _enableBiometricAuth,
        'enableAutoSync': _enableAutoSync,
        'enableCloudBackup': _enableCloudBackup,
        'dataRetentionPeriod': _dataRetentionPeriod,
        'enableDataExport': _enableDataExport,
        'enableDataDeletion': _enableDataDeletion,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Privacy settings saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error saving privacy settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving privacy settings: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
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
            title: AppTheme.gradientText(
              'Privacy Settings',
              style: ResponsiveTypography.headline1(context),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              if (_isSaving)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                GlassTextButton(
                  onPressed: _savePrivacySettings,
                  child: Text(
                    'Save',
                    style: glassTextStyle(
                      Theme.of(context).textTheme.bodyLarge,
                      color: Colors.white,
                    ),
                  ),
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
                      _buildSectionCard(
                        title: 'Profile Privacy',
                        icon: Icons.person,
                        children: [
                          _buildSwitchField(
                            label: 'Profile Visibility',
                            subtitle: 'Allow other users to see your profile',
                            value: _profileVisibility,
                            onChanged: (value) =>
                                setState(() => _profileVisibility = value),
                          ),
                          _buildSwitchField(
                            label: 'Show Online Status',
                            subtitle: 'Display when you\'re online to friends',
                            value: _showOnlineStatus,
                            onChanged: (value) =>
                                setState(() => _showOnlineStatus = value),
                          ),
                          _buildSwitchField(
                            label: 'Allow Friend Requests',
                            subtitle:
                                'Let other users send you friend requests',
                            value: _allowFriendRequests,
                            onChanged: (value) =>
                                setState(() => _allowFriendRequests = value),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Activity Privacy
                      _buildSectionCard(
                        title: 'Activity Privacy',
                        icon: Icons.visibility,
                        children: [
                          _buildSwitchField(
                            label: 'Show Study Progress',
                            subtitle: 'Display your study progress to friends',
                            value: _showStudyProgress,
                            onChanged: (value) =>
                                setState(() => _showStudyProgress = value),
                          ),
                          _buildSwitchField(
                            label: 'Show Achievements',
                            subtitle: 'Display your achievements to others',
                            value: _showAchievements,
                            onChanged: (value) =>
                                setState(() => _showAchievements = value),
                          ),
                          _buildSwitchField(
                            label: 'Show Battle History',
                            subtitle: 'Display your battle results to others',
                            value: _showBattleHistory,
                            onChanged: (value) =>
                                setState(() => _showBattleHistory = value),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Invitations
                      _buildSectionCard(
                        title: 'Invitations',
                        icon: Icons.mail,
                        children: [
                          _buildSwitchField(
                            label: 'Allow Battle Invites',
                            subtitle: 'Let others invite you to battles',
                            value: _allowBattleInvites,
                            onChanged: (value) =>
                                setState(() => _allowBattleInvites = value),
                          ),
                          _buildSwitchField(
                            label: 'Allow Group Invites',
                            subtitle: 'Let others invite you to study groups',
                            value: _allowGroupInvites,
                            onChanged: (value) =>
                                setState(() => _allowGroupInvites = value),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Data Collection
                      _buildSectionCard(
                        title: 'Data Collection',
                        icon: Icons.analytics,
                        children: [
                          _buildSwitchField(
                            label: 'Enable Data Collection',
                            subtitle:
                                'Allow collection of usage data to improve the app',
                            value: _enableDataCollection,
                            onChanged: (value) =>
                                setState(() => _enableDataCollection = value),
                          ),
                          _buildSwitchField(
                            label: 'Enable Analytics',
                            subtitle: 'Share anonymous usage statistics',
                            value: _enableAnalytics,
                            onChanged: (value) =>
                                setState(() => _enableAnalytics = value),
                          ),
                          _buildSwitchField(
                            label: 'Enable Crash Reporting',
                            subtitle:
                                'Automatically report app crashes to help fix issues',
                            value: _enableCrashReporting,
                            onChanged: (value) =>
                                setState(() => _enableCrashReporting = value),
                          ),
                          _buildSwitchField(
                            label: 'Enable Personalized Ads',
                            subtitle: 'Show ads based on your interests',
                            value: _enablePersonalizedAds,
                            onChanged: (value) =>
                                setState(() => _enablePersonalizedAds = value),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Location & Security
                      _buildSectionCard(
                        title: 'Location & Security',
                        icon: Icons.security,
                        children: [
                          _buildSwitchField(
                            label: 'Enable Location Tracking',
                            subtitle: 'Allow the app to access your location',
                            value: _enableLocationTracking,
                            onChanged: (value) =>
                                setState(() => _enableLocationTracking = value),
                          ),
                          _buildSwitchField(
                            label: 'Enable Biometric Authentication',
                            subtitle:
                                'Use fingerprint or face recognition for login',
                            value: _enableBiometricAuth,
                            onChanged: (value) =>
                                setState(() => _enableBiometricAuth = value),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Data Management
                      _buildSectionCard(
                        title: 'Data Management',
                        icon: Icons.storage,
                        children: [
                          _buildSwitchField(
                            label: 'Enable Auto Sync',
                            subtitle:
                                'Automatically sync your data across devices',
                            value: _enableAutoSync,
                            onChanged: (value) =>
                                setState(() => _enableAutoSync = value),
                          ),
                          _buildSwitchField(
                            label: 'Enable Cloud Backup',
                            subtitle: 'Backup your data to the cloud',
                            value: _enableCloudBackup,
                            onChanged: (value) =>
                                setState(() => _enableCloudBackup = value),
                          ),
                          _buildDropdownField(
                            label: 'Data Retention Period',
                            value: _dataRetentionPeriod,
                            items: _dataRetentionOptions,
                            onChanged: (value) =>
                                setState(() => _dataRetentionPeriod = value!),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Data Rights
                      _buildSectionCard(
                        title: 'Your Data Rights',
                        icon: Icons.privacy_tip,
                        children: [
                          _buildSwitchField(
                            label: 'Enable Data Export',
                            subtitle: 'Allow downloading your personal data',
                            value: _enableDataExport,
                            onChanged: (value) =>
                                setState(() => _enableDataExport = value),
                          ),
                          _buildSwitchField(
                            label: 'Enable Data Deletion',
                            subtitle:
                                'Allow permanent deletion of your account and data',
                            value: _enableDataDeletion,
                            onChanged: (value) =>
                                setState(() => _enableDataDeletion = value),
                          ),
                          const SizedBox(height: 16),
                          _buildInfoCard(
                            title: 'GDPR Compliance',
                            content:
                                'You have the right to access, modify, or delete your personal data at any time. Contact us at privacy@flaire.com for assistance.',
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: glassTextStyle(
                  ResponsiveTypography.headline2(context),
                  color: Colors.white,
                ).copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSwitchField({
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(
        label,
        style: glassTextStyle(
          ResponsiveTypography.body1(context),
          color: Colors.white,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: glassTextStyle(
          ResponsiveTypography.body2(context),
          color: Colors.white.withValues(alpha: 0.9),
        ),
      ),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      thumbColor: const WidgetStatePropertyAll(Colors.white),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: glassTextStyle(
            ResponsiveTypography.title2(context),
            color: Colors.white,
          ).copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.6), width: 2),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.1),
          ),
          dropdownColor: Colors.black.withValues(alpha: 0.9),
          style: glassTextStyle(
            ResponsiveTypography.body1(context),
            color: Colors.white,
          ),
          items: items.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Text(
                _formatRetentionPeriod(item),
                style: const TextStyle(color: Colors.white),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String content,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: glassTextStyle(
                  ResponsiveTypography.title3(context),
                  color: Colors.white,
                ).copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                content,
                style: glassTextStyle(
                  ResponsiveTypography.body2(context),
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatRetentionPeriod(String period) {
    switch (period) {
      case '30_days':
        return '30 Days';
      case '6_months':
        return '6 Months';
      case '1_year':
        return '1 Year';
      case '2_years':
        return '2 Years';
      case 'indefinite':
        return 'Indefinite';
      default:
        return period;
    }
  }
}
