import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../../config/responsive_typography.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/settings/settings_section_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/settings/settings_tile_widget.dart';
import '../../widgets/settings/profile_header_widget.dart';
import '../../widgets/settings/theme_selector_widget.dart';
import '../../widgets/settings/theme_toggle_widget.dart';
import 'study_reminders_screen.dart';
import 'sound_settings_screen.dart';
import '../../widgets/settings/notification_settings_widget.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/language/language_selector_widget.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import 'marketplace_notification_preferences_screen.dart';
import 'email_digest_preferences_screen.dart';
import 'visual_content_preferences_screen.dart';
import 'cache_management_screen.dart';

/// Settings Screen
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GradientScaffold(
          body: CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 120,
                floating: false,
                pinned: true,
                backgroundColor: AppTheme.primaryColor,
                flexibleSpace: FlexibleSpaceBar(
                  title: Builder(
                    builder: (context) => Text(
                      'Settings',
                      style: glassTextStyle(
                        ResponsiveTypography.headline1(context),
                        color: Colors.white,
                      ),
                    ),
                  ),
                  background: const SizedBox.shrink(),
                ),
              ),

              // Content
              SliverPadding(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Frosted banner + Profile Header
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppTheme.spacingM),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            'Customize your experience',
                            style: glassTextStyle(
                              ResponsiveTypography.headline3(context),
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppTheme.spacingM),

                    // Profile Header
                    ProfileHeaderWidget(
                      onEditProfile: _editProfile,
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Appearance Settings
                    SettingsSectionWidget(
                      title: 'Appearance',
                      children: [
                        // Modern Theme Toggle
                        const ThemeToggleWidget(),

                        const SizedBox(height: 16),

                        // Legacy Theme Selector (for backward compatibility)
                        ThemeSelectorWidget(
                          onThemeChanged: _changeTheme,
                        ),

                        const SizedBox(height: 16),

                        // Language Selector
                        const LanguageQuickSelector(showLabel: true),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Study Settings
                    SettingsSectionWidget(
                      title: 'Study Preferences',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.school,
                          title: 'Study Reminders',
                          subtitle: 'Set daily study reminders',
                          onTap: _openStudyReminders,
                        ),
                        SettingsTileWidget(
                          icon: Icons.timer,
                          title: 'Session Duration',
                          subtitle: 'Default study session length',
                          onTap: _openSessionDuration,
                        ),
                        SettingsTileWidget(
                          icon: Icons.volume_up,
                          title: 'Sound Effects',
                          subtitle: 'Enable/disable study sounds',
                          onTap: _openSoundSettings,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Visual Content Settings (Phase 1 - Enhancement #2)
                    SettingsSectionWidget(
                      title: 'Visual Content Preferences',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.auto_awesome,
                          title: 'Diagram Preferences',
                          subtitle:
                              'Customize diagram style, complexity, and colors',
                          onTap: _openVisualContentPreferences,
                        ),
                        SettingsTileWidget(
                          icon: Icons.cached,
                          title: 'Cache Management',
                          subtitle: 'View cached diagrams and storage usage',
                          onTap: _openCacheManagement,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Notification Settings
                    SettingsSectionWidget(
                      title: 'Notifications',
                      children: [
                        NotificationSettingsWidget(
                          onNotificationSettingsChanged:
                              _updateNotificationSettings,
                        ),
                        SettingsTileWidget(
                          icon: Icons.storefront,
                          title: 'Marketplace Notifications',
                          subtitle: 'Customize marketplace alerts',
                          onTap: _openMarketplaceNotifications,
                        ),
                        SettingsTileWidget(
                          icon: Icons.email,
                          title: 'Email Digests',
                          subtitle: 'Manage email notification summaries',
                          onTap: _openEmailDigests,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Privacy & Security
                    SettingsSectionWidget(
                      title: 'Privacy & Security',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.devices,
                          title: 'Connected Devices',
                          subtitle: 'Manage your logged-in devices',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.connectedDevicesRoute),
                        ),
                        SettingsTileWidget(
                          icon: Icons.privacy_tip,
                          title: 'Privacy Policy',
                          subtitle: 'Read our privacy policy',
                          onTap: _openPrivacyPolicy,
                        ),
                        SettingsTileWidget(
                          icon: Icons.security,
                          title: 'Data Security',
                          subtitle: 'Manage your data security',
                          onTap: _openDataSecurity,
                        ),
                        SettingsTileWidget(
                          icon: Icons.backup,
                          title: 'Data Backup',
                          subtitle: 'Backup and restore your data',
                          onTap: _openDataBackup,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Support & Help
                    SettingsSectionWidget(
                      title: 'Support & Help',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.help_outline,
                          title: 'Help Center',
                          subtitle: 'Get help and support',
                          onTap: _openHelpCenter,
                        ),
                        SettingsTileWidget(
                          icon: Icons.feedback,
                          title: 'Send Feedback',
                          subtitle: 'Share your thoughts with us',
                          onTap: _sendFeedback,
                        ),
                        SettingsTileWidget(
                          icon: Icons.info_outline,
                          title: 'About',
                          subtitle: 'App version and information',
                          onTap: _openAbout,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Advanced Features
                    SettingsSectionWidget(
                      title: 'Advanced Features',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.gesture,
                          title: 'Gesture Controls',
                          subtitle: 'Customize swipe and tap gestures',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.gestureControlsRoute),
                        ),
                        SettingsTileWidget(
                          icon: Icons.accessibility_new,
                          title: 'Accessibility',
                          subtitle: 'Screen reader, high contrast, and more',
                          onTap: _openAccessibilitySettings,
                        ),
                        SettingsTileWidget(
                          icon: Icons.language,
                          title: 'Language & Translation',
                          subtitle: 'Multi-language support and learning',
                          onTap: _openLanguageSettings,
                        ),
                        SettingsTileWidget(
                          icon: Icons.offline_bolt,
                          title: 'Offline Management',
                          subtitle: 'Manage offline data and sync',
                          onTap: _openOfflineManagement,
                        ),
                      ],
                    ),

                    // Gamification
                    SettingsSectionWidget(
                      title: 'Gamification',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.account_tree,
                          title: 'Skill Trees',
                          subtitle: 'Track your learning progress',
                          onTap: _openSkillTrees,
                        ),
                      ],
                    ),

                    // Advanced AI Features
                    SettingsSectionWidget(
                      title: 'AI Features',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.lightbulb,
                          title: 'Automated Insights',
                          subtitle: 'AI-generated learning insights',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.automatedInsightsRoute),
                        ),
                        SettingsTileWidget(
                          icon: Icons.tune,
                          title: 'Adaptive Difficulty',
                          subtitle: 'Auto-adjusting learning difficulty',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.adaptiveDifficultyRoute),
                        ),
                        SettingsTileWidget(
                          icon: Icons.schedule,
                          title: 'Smart Study Scheduling',
                          subtitle: 'AI-optimized study plans',
                          onTap: _openSmartStudyScheduling,
                        ),
                        SettingsTileWidget(
                          icon: Icons.route,
                          title: 'Learning Paths',
                          subtitle: 'Personalized learning journeys',
                          onTap: _openPersonalizedLearningPaths,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Account Actions
                    SettingsSectionWidget(
                      title: 'Account',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.logout,
                          title: 'Sign Out',
                          subtitle: 'Sign out of your account',
                          onTap: _signOut,
                          isDestructive: true,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingXL),
                    // Bottom padding for glassmorphic nav bar
                    const SizedBox(height: 100),
                  ]),
                ),
              ),
            ],
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.settingsRoute,
          ),
        ),
      ],
    );
  }

  void _editProfile() {
    // Navigate to profile edit screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile editing is available in the Profile section.'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _changeTheme(String theme) {
    final themeProvider = context.read<ThemeProvider>();
    // Map string to ThemeMode safely
    switch (theme.toLowerCase()) {
      case 'dark':
        themeProvider.setThemeMode(ThemeMode.dark);
        break;
      case 'light':
        themeProvider.setThemeMode(ThemeMode.light);
        break;
      default:
        themeProvider.setThemeMode(ThemeMode.system);
    }
  }

  void _openStudyReminders() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const StudyRemindersScreen(),
      ),
    );
  }

  void _openSessionDuration() {
    // Open session duration settings
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Session duration settings are available in Study Settings.'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _openSoundSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SoundSettingsScreen(),
      ),
    );
  }

  void _updateNotificationSettings(Map<String, bool> settings) {
    // Update notification settings
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Notification settings updated!'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _openMarketplaceNotifications() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to access notification settings'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            MarketplaceNotificationPreferencesScreen(userId: userId),
      ),
    );
  }

  void _openEmailDigests() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to access email digest settings'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EmailDigestPreferencesScreen(userId: userId),
      ),
    );
  }

  void _openPrivacyPolicy() {
    // Open privacy policy
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Privacy policy is available in the Legal section.'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _openDataSecurity() {
    // Open data security settings
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Data security settings are available in Security Settings.'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _openDataBackup() {
    // Open data backup settings
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data backup is available in the Backup & Sync section.'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _openHelpCenter() {
    // Open help center
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Help center is available in the Help & Support section.'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _sendFeedback() {
    // Open feedback form
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Feedback form is available in the Help & Support section.'),
        backgroundColor: AppTheme.infoColor,
      ),
    );
  }

  void _openAbout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About Flaire'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version: 1.0.0'),
            SizedBox(height: 8),
            Text('Build: 2024.01.01'),
            SizedBox(height: 8),
            Text(
                'Flaire is an AI-powered study platform designed to help you learn more effectively.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _signOut() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<AuthProvider>().signOut();
              AppRouter.pushNamedAndRemoveUntil(context, AppRouter.loginRoute);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  void _openAccessibilitySettings() {
    AppRouter.pushNamed(context, AppRouter.accessibilitySettingsRoute);
  }

  void _openLanguageSettings() {
    AppRouter.pushNamed(context, AppRouter.languageSettingsRoute);
  }

  void _openOfflineManagement() {
    AppRouter.pushNamed(context, AppRouter.offlineManagementRoute);
  }

  void _openSkillTrees() {
    AppRouter.pushNamed(context, AppRouter.skillTreesRoute);
  }

  void _openSmartStudyScheduling() {
    AppRouter.pushNamed(context, AppRouter.smartStudySchedulingRoute);
  }

  void _openPersonalizedLearningPaths() {
    AppRouter.pushNamed(context, AppRouter.personalizedLearningPathsRoute);
  }

  void _openVisualContentPreferences() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to access visual preferences'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VisualContentPreferencesScreen(userId: userId),
      ),
    );
  }

  void _openCacheManagement() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to access cache management'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CacheManagementScreen(),
      ),
    );
  }
}
