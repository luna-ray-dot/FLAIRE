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
import '../../widgets/common/verified_badge.dart';
import '../../services/admin/kyc_verification_service.dart';
import '../../models/admin/verification_request.dart';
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
import 'verification_application_screen.dart';
import 'ban_appeal_screen.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/notification_bell_icon.dart';
import '../../utils/test_notifications.dart';

/// Settings Screen
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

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
                      l10n?.settings ?? 'Settings',
                      style: glassTextStyle(
                        ResponsiveTypography.headline1(context),
                        color: Colors.white,
                      ),
                    ),
                  ),
                  background: const SizedBox.shrink(),
                ),
                actions: const [
                  NotificationBellIcon(),
                ],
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
                            l10n?.customizeExperience ??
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
                      title: l10n?.appearance ?? 'Appearance',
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
                      title: l10n?.studyPreferences ?? 'Study Preferences',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.school,
                          title: l10n?.studyReminders ?? 'Study Reminders',
                          subtitle: l10n?.setDailyReminders ??
                              'Set daily study reminders',
                          onTap: _openStudyReminders,
                        ),
                        SettingsTileWidget(
                          icon: Icons.timer,
                          title: l10n?.sessionDuration ?? 'Session Duration',
                          subtitle: l10n?.defaultSessionLength ??
                              'Default study session length',
                          onTap: _openSessionDuration,
                        ),
                        SettingsTileWidget(
                          icon: Icons.volume_up,
                          title: l10n?.soundEffects ?? 'Sound Effects',
                          subtitle: l10n?.enableDisableSounds ??
                              'Enable/disable study sounds',
                          onTap: _openSoundSettings,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Visual Content Settings (Phase 1 - Enhancement #2)
                    SettingsSectionWidget(
                      title: l10n?.visualContentPreferences ??
                          'Visual Content Preferences',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.auto_awesome,
                          title:
                              l10n?.diagramPreferences ?? 'Diagram Preferences',
                          subtitle: l10n?.customizeDiagramStyle ??
                              'Customize diagram style, complexity, and colors',
                          onTap: _openVisualContentPreferences,
                        ),
                        SettingsTileWidget(
                          icon: Icons.cached,
                          title: l10n?.cacheManagement ?? 'Cache Management',
                          subtitle: l10n?.viewCachedDiagrams ??
                              'View cached diagrams and storage usage',
                          onTap: _openCacheManagement,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Notification Settings
                    SettingsSectionWidget(
                      title: l10n?.notifications ?? 'Notifications',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.notifications_active,
                          title: 'View All Notifications',
                          subtitle: 'See all your notifications and updates',
                          onTap: () {
                            AppRouter.pushNamed(
                                context, AppRouter.notificationsListRoute);
                          },
                        ),
                        NotificationSettingsWidget(
                          onNotificationSettingsChanged:
                              _updateNotificationSettings,
                        ),
                        SettingsTileWidget(
                          icon: Icons.storefront,
                          title: l10n?.marketplaceNotifications ??
                              'Marketplace Notifications',
                          subtitle: l10n?.customizeMarketplaceAlerts ??
                              'Customize marketplace alerts',
                          onTap: _openMarketplaceNotifications,
                        ),
                        SettingsTileWidget(
                          icon: Icons.email,
                          title: l10n?.emailDigests ?? 'Email Digests',
                          subtitle: l10n?.manageEmailNotifications ??
                              'Manage email notification summaries',
                          onTap: _openEmailDigests,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Privacy & Security
                    SettingsSectionWidget(
                      title: l10n?.privacySecurity ?? 'Privacy & Security',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.devices,
                          title: l10n?.connectedDevices ?? 'Connected Devices',
                          subtitle: l10n?.manageDevices ??
                              'Manage your logged-in devices',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.connectedDevicesRoute),
                        ),
                        SettingsTileWidget(
                          icon: Icons.privacy_tip,
                          title: l10n?.privacyPolicy ?? 'Privacy Policy',
                          subtitle: l10n?.readPrivacyPolicy ??
                              'Read our privacy policy',
                          onTap: _openPrivacyPolicy,
                        ),
                        SettingsTileWidget(
                          icon: Icons.security,
                          title: l10n?.dataSecurity ?? 'Data Security',
                          subtitle: l10n?.manageDataSecurity ??
                              'Manage your data security',
                          onTap: _openDataSecurity,
                        ),
                        SettingsTileWidget(
                          icon: Icons.backup,
                          title: l10n?.dataBackup ?? 'Data Backup',
                          subtitle: l10n?.backupRestore ??
                              'Backup and restore your data',
                          onTap: _openDataBackup,
                        ),
                        SettingsTileWidget(
                          icon: Icons.family_restroom,
                          title: 'Observer Access',
                          subtitle:
                              'Invite parents/teachers to view your progress',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.observerInvitationsRoute),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Support & Help
                    SettingsSectionWidget(
                      title: l10n?.supportHelp ?? 'Support & Help',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.help_outline,
                          title: l10n?.helpCenter ?? 'Help Center',
                          subtitle:
                              l10n?.getHelpSupport ?? 'Get help and support',
                          onTap: _openHelpCenter,
                        ),
                        SettingsTileWidget(
                          icon: Icons.feedback,
                          title: l10n?.sendFeedback ?? 'Send Feedback',
                          subtitle: l10n?.shareThoughts ??
                              'Share your thoughts with us',
                          onTap: _sendFeedback,
                        ),
                        SettingsTileWidget(
                          icon: Icons.info_outline,
                          title: l10n?.about ?? 'About',
                          subtitle: l10n?.appVersionInfo ??
                              'App version and information',
                          onTap: _openAbout,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Advanced Features
                    SettingsSectionWidget(
                      title: l10n?.advancedFeatures ?? 'Advanced Features',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.gesture,
                          title: l10n?.gestureControls ?? 'Gesture Controls',
                          subtitle: l10n?.customizeGestures ??
                              'Customize swipe and tap gestures',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.gestureControlsRoute),
                        ),
                        SettingsTileWidget(
                          icon: Icons.accessibility_new,
                          title: l10n?.accessibility ?? 'Accessibility',
                          subtitle: l10n?.accessibilityOptions ??
                              'Screen reader, high contrast, and more',
                          onTap: _openAccessibilitySettings,
                        ),
                        SettingsTileWidget(
                          icon: Icons.language,
                          title: l10n?.languageTranslation ??
                              'Language & Translation',
                          subtitle: l10n?.multiLanguageSupport ??
                              'Multi-language support and learning',
                          onTap: _openLanguageSettings,
                        ),
                        // Offline Management - runs automatically in background
                      ],
                    ),

                    // Gamification
                    SettingsSectionWidget(
                      title: l10n?.gamification ?? 'Gamification',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.account_tree,
                          title: l10n?.skillTrees ?? 'Skill Trees',
                          subtitle: l10n?.trackProgress ??
                              'Track your learning progress',
                          onTap: _openSkillTrees,
                        ),
                      ],
                    ),

                    // Advanced AI Features
                    SettingsSectionWidget(
                      title: l10n?.aiFeatures ?? 'AI Features',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.lightbulb,
                          title:
                              l10n?.automatedInsights ?? 'Automated Insights',
                          subtitle: l10n?.aiGeneratedInsights ??
                              'AI-generated learning insights',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.automatedInsightsRoute),
                        ),
                        SettingsTileWidget(
                          icon: Icons.tune,
                          title:
                              l10n?.adaptiveDifficulty ?? 'Adaptive Difficulty',
                          subtitle: l10n?.autoAdjustDifficulty ??
                              'Auto-adjusting learning difficulty',
                          onTap: () => Navigator.pushNamed(
                              context, AppRouter.adaptiveDifficultyRoute),
                        ),
                        // Smart Study Scheduling - runs automatically in background
                        SettingsTileWidget(
                          icon: Icons.route,
                          title: l10n?.learningPaths ?? 'Learning Paths',
                          subtitle: l10n?.personalizedJourneys ??
                              'Personalized learning journeys',
                          onTap: _openPersonalizedLearningPaths,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Debug & Testing (Development only)
                    SettingsSectionWidget(
                      title: 'Debug & Testing',
                      children: [
                        SettingsTileWidget(
                          icon: Icons.bug_report,
                          title: 'Test Notifications',
                          subtitle: 'Send test notifications to verify system',
                          onTap: _showTestNotificationsDialog,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spacingL),

                    // Account Actions & Verification
                    SettingsSectionWidget(
                      title: l10n?.account ?? 'Account',
                      children: [
                        // Verification Application
                        _buildVerificationTile(),

                        // Ban Appeal (only show if banned)
                        _buildBanAppealTile(),

                        SettingsTileWidget(
                          icon: Icons.logout,
                          title: l10n?.logout ?? 'Sign Out',
                          subtitle: l10n?.signOutAccount ??
                              'Sign out of your account',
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

  void _showTestNotificationsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Test Notifications'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Send test notifications to verify the system:'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await TestNotifications.sendTestGroupInvite();
                _showSuccessSnackBar('Test group invite sent');
              },
              icon: const Icon(Icons.group),
              label: const Text('Group Invite'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await TestNotifications.sendTestFriendRequest();
                _showSuccessSnackBar('Test friend request sent');
              },
              icon: const Icon(Icons.person_add),
              label: const Text('Friend Request'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await TestNotifications.sendTestBattleChallenge();
                _showSuccessSnackBar('Test battle challenge sent');
              },
              icon: const Icon(Icons.sports_esports),
              label: const Text('Battle Challenge'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await TestNotifications.sendAllTestNotifications();
                _showSuccessSnackBar('All test notifications sent');
              },
              icon: const Icon(Icons.send),
              label: const Text('Send All Tests'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await TestNotifications.clearTestNotifications();
                _showSuccessSnackBar('Test notifications cleared');
              },
              icon: const Icon(Icons.clear_all),
              label: const Text('Clear Test Notifications'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.errorColor,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
        duration: const Duration(seconds: 2),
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

  // _openOfflineManagement removed - runs automatically in background

  void _openSkillTrees() {
    AppRouter.pushNamed(context, AppRouter.skillTreesRoute);
  }

  // _openSmartStudyScheduling removed - runs automatically in background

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

  /// Build verification tile with status indicator
  Widget _buildVerificationTile() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;
    final isVerified = user?.isVerifiedCreator ?? false;

    if (isVerified) {
      // Already verified - show verified status
      return SettingsTileWidget(
        icon: Icons.verified,
        title: 'Verified Creator',
        subtitle: 'You are a verified creator',
        trailing: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            VerifiedBadge.medium(),
            SizedBox(width: 4),
          ],
        ),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Congratulations! You\'re already verified.'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        },
      );
    }

    // Not verified - show apply for verification option
    return FutureBuilder<VerificationRequest?>(
      future:
          KYCVerificationService().getLatestVerificationRequest(user?.id ?? ''),
      builder: (context, snapshot) {
        final request = snapshot.data;

        String subtitle = 'Apply for the verified badge';
        IconData icon = Icons.verified_outlined;

        if (request != null) {
          switch (request.status) {
            case VerificationStatus.pending:
            case VerificationStatus.underReview:
              subtitle = 'Application under review';
              icon = Icons.hourglass_top;
              break;
            case VerificationStatus.rejected:
              subtitle = 'Application rejected - Reapply';
              icon = Icons.error_outline;
              break;
            case VerificationStatus.additionalInfoRequired:
              subtitle = 'Additional info needed';
              icon = Icons.info_outline;
              break;
            default:
              break;
          }
        }

        return SettingsTileWidget(
          icon: icon,
          title: 'Apply for Verification',
          subtitle: subtitle,
          onTap: () => _openVerificationApplication(),
        );
      },
    );
  }

  /// Build ban appeal tile (only shows if user is banned)
  Widget _buildBanAppealTile() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;
    final isBanned = user?.isBlocked ?? false;

    if (!isBanned) {
      // Not banned - don't show the tile
      return const SizedBox.shrink();
    }

    // User is banned - show appeal option
    return FutureBuilder<BanAppeal?>(
      future: KYCVerificationService().getPendingBanAppeal(user?.id ?? ''),
      builder: (context, snapshot) {
        final appeal = snapshot.data;

        String subtitle = 'Contest your account suspension';
        IconData icon = Icons.gavel;

        if (appeal != null) {
          switch (appeal.status) {
            case BanAppealStatus.pending:
            case BanAppealStatus.underReview:
              subtitle = 'Appeal under review';
              icon = Icons.hourglass_top;
              break;
            case BanAppealStatus.rejected:
              subtitle = 'Appeal denied - You may reapply';
              icon = Icons.thumb_down;
              break;
            default:
              break;
          }
        }

        return SettingsTileWidget(
          icon: icon,
          title: 'Appeal Ban',
          subtitle: subtitle,
          onTap: () => _openBanAppeal(),
        );
      },
    );
  }

  void _openVerificationApplication() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const VerificationApplicationScreen(),
      ),
    );
  }

  void _openBanAppeal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const BanAppealScreen(),
      ),
    );
  }
}
