import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/auth_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../services/sound_service.dart';

/// Drawer navigation widget
class DrawerNavigationWidget extends StatelessWidget {
  const DrawerNavigationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          // Drawer Header
          _buildDrawerHeader(),

          // Navigation Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildNavigationSection('Study', [
                  _buildDrawerItem(
                    icon: Icons.school,
                    title: 'Study Sessions',
                    subtitle: 'Continue your learning',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.studyRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.quiz,
                    title: 'Practice Exams',
                    subtitle: 'Test your knowledge',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.examsRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.quiz,
                    title: 'Review Failed',
                    subtitle: 'Improve weak areas',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.reviewRoute),
                  ),
                ]),
                _buildNavigationSection('Content', [
                  _buildDrawerItem(
                    icon: Icons.folder,
                    title: 'My Documents',
                    subtitle: 'Manage your files',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.documentsRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.upload,
                    title: 'Upload Document',
                    subtitle: 'Add new study material',
                    onTap: () => _navigateToRoute(
                        context, AppRouter.documentUploadRoute),
                  ),
                ]),
                _buildNavigationSection('Marketplace', [
                  _buildDrawerItem(
                    icon: Icons.storefront,
                    title: 'Study Marketplace',
                    subtitle: 'Buy & sell study materials',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.marketplaceRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.publish,
                    title: 'Publish Content',
                    subtitle: 'Share your notes & decks',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.publishRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.shopping_cart,
                    title: 'My Cart',
                    subtitle: 'View cart items',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.cartRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.lock_open,
                    title: 'My Unlocked Content',
                    subtitle: 'Access purchased items',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.unlockedNotesRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.card_giftcard,
                    title: 'Referrals',
                    subtitle: 'Invite friends, earn LP',
                    onTap: () => _navigateToRoute(
                      context,
                      AppRouter.referralDashboardRoute,
                      arguments: {
                        'userId': context.read<AuthProvider>().user?.id,
                      },
                    ),
                  ),
                  _buildDrawerItem(
                    icon: Icons.analytics,
                    title: 'Creator Analytics',
                    subtitle: 'Track your sales',
                    onTap: () => _navigateToRoute(
                      context,
                      AppRouter.creatorAnalyticsRoute,
                      arguments: {
                        'creatorId': context.read<AuthProvider>().user?.id,
                      },
                    ),
                  ),
                ]),
                _buildNavigationSection('Progress', [
                  _buildDrawerItem(
                    icon: Icons.analytics,
                    title: 'Analytics',
                    subtitle: 'View your progress',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.analyticsRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.leaderboard,
                    title: 'Leaderboard',
                    subtitle: 'Compare with others',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.analyticsRoute),
                  ),
                ]),
                _buildNavigationSection('Support', [
                  _buildDrawerItem(
                    icon: Icons.chat,
                    title: 'AI Tutor',
                    subtitle: 'Get help from AI',
                    onTap: () => _navigateToRoute(context, AppRouter.chatRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.help_outline,
                    title: 'Help & Support',
                    subtitle: 'Get assistance',
                    onTap: () => _navigateToRoute(context, AppRouter.helpRoute),
                  ),
                ]),
                _buildNavigationSection('Quick Controls', [
                  _buildSoundToggle(),
                ]),
                _buildNavigationSection('Account', [
                  _buildDrawerItem(
                    icon: Icons.settings,
                    title: 'Settings',
                    subtitle: 'App preferences',
                    onTap: () =>
                        _navigateToRoute(context, AppRouter.settingsRoute),
                  ),
                  _buildDrawerItem(
                    icon: Icons.logout,
                    title: 'Sign Out',
                    subtitle: 'Sign out of your account',
                    onTap: () => _signOut(context),
                    isDestructive: true,
                  ),
                ]),
              ],
            ),
          ),

          // App Version
          _buildAppVersion(),
        ],
      ),
    );
  }

  Widget _buildDrawerHeader() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;
        final displayName = user?.displayName ?? 'User';
        final email = user?.email ?? 'No email';

        return Container(
          height: 200,
          decoration: const BoxDecoration(
            gradient: AppTheme.primaryGradient,
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Avatar or App Logo
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    ),
                    child: user?.profilePhoto != null
                        ? ClipRRect(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusL),
                            child: CachedNetworkImage(
                              imageUrl: user!.profilePhoto!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                              errorWidget: (context, url, error) =>
                                  const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 30,
                          ),
                  ),

                  const SizedBox(height: AppTheme.spacingM),

                  // User Info
                  Text(
                    'Welcome back, $displayName!',
                    style: AppTheme.headline6.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTheme.spacingXS),
                  Text(
                    email,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white70,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavigationSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.spacingL,
            AppTheme.spacingL,
            AppTheme.spacingL,
            AppTheme.spacingS,
          ),
          child: Text(
            title,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textTertiary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ...children,
      ],
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isDestructive
              ? AppTheme.errorColor.withValues(alpha: 0.1)
              : AppTheme.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: Icon(
          icon,
          color: isDestructive ? AppTheme.errorColor : AppTheme.primaryColor,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: AppTheme.bodyLarge.copyWith(
          fontWeight: FontWeight.w600,
          color: isDestructive ? AppTheme.errorColor : AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTheme.bodyMedium.copyWith(
          color: AppTheme.textSecondary,
        ),
      ),
      onTap: onTap,
    );
  }

  Widget _buildAppVersion() {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final version =
            snapshot.hasData ? 'Flaire v${snapshot.data!.version}' : 'Flaire';

        return Container(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: Text(
            version,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textTertiary,
            ),
          ),
        );
      },
    );
  }

  void _navigateToRoute(BuildContext context, String route, {Map<String, dynamic>? arguments}) {
    Navigator.of(context).pop();
    AppRouter.pushNamed(context, route, arguments: arguments);
  }

  void _signOut(BuildContext context) {
    Navigator.of(context).pop();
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

  /// Build sound toggle widget
  Widget _buildSoundToggle() {
    return Consumer<SoundService>(
      builder: (context, soundService, child) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
          ),
          child: ListTile(
            leading: Icon(
              soundService.soundsEnabled ? Icons.volume_up : Icons.volume_off,
              color: soundService.soundsEnabled
                  ? AppTheme.primaryColor
                  : Colors.grey,
            ),
            title: Text(
              'Sound Effects',
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            subtitle: Text(
              soundService.soundsEnabled ? 'Enabled' : 'Disabled',
              style: AppTheme.bodySmall.copyWith(
                color: soundService.soundsEnabled
                    ? AppTheme.primaryColor
                    : Colors.grey,
              ),
            ),
            trailing: Switch(
              value: soundService.soundsEnabled,
              onChanged: (value) async {
                await soundService.setSoundsEnabled(value);
                if (value) {
                  await soundService.playButtonTap();
                }
              },
              activeThumbColor: AppTheme.primaryColor,
            ),
            onTap: () async {
              final newValue = !soundService.soundsEnabled;
              await soundService.setSoundsEnabled(newValue);
              if (newValue) {
                await soundService.playButtonTap();
              }
            },
          ),
        );
      },
    );
  }
}
