// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../theme/app_theme.dart';
import '../../providers/user_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import 'edit_profile_screen.dart';
import 'study_stats_screen.dart';
import 'achievements_screen.dart';
import '../battle_statistics_screen.dart';
import '../settings/privacy_settings_screen.dart'; // Moved to settings folder
import 'help_support_screen.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import '../../widgets/journal/floating_journal_button.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<UserProvider>().loadUser(auth.user!.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Stack(
      children: [
        Scaffold(
          backgroundColor: Colors.transparent,
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: gradientProvider.currentGradient,
            ),
            child: Consumer2<UserProvider, AuthProvider>(
              builder: (context, userProvider, authProvider, child) {
                if (userProvider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                final user = userProvider.user ?? authProvider.user;
                if (user == null) {
                  return _buildErrorState();
                }

                return CustomScrollView(
                  slivers: [
                    _buildProfileHeader(user),
                    _buildXPSection(user),
                    _buildAchievementsPreview(user),
                    _buildStatsSection(user),
                    _buildQuickActions(),
                    _buildSettingsSection(),
                    // Bottom padding for glassmorphic nav bar
                    SliverPadding(padding: const EdgeInsets.only(bottom: 100)),
                  ],
                );
              },
            ),
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.profileRoute,
          ),
        ),
        // Floating Journal Button
        const FloatingJournalButton(),
      ],
    );
  }

  Widget _buildProfileHeader(user) {
    return SliverAppBar(
      expandedHeight: 200,
      floating: false,
      pinned: true,
      backgroundColor: AppTheme.primaryColor,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          user.displayName,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryColor,
                AppTheme.primaryColor.withValues(alpha: 0.8),
              ],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: 20,
                top: 100,
                child: CircleAvatar(
                  radius: 50,
                  child: user.profilePhoto != null
                      ? ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: user.profilePhoto!,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                            placeholder: (context, url) =>
                                const CircularProgressIndicator(),
                            errorWidget: (context, url, error) =>
                                const Icon(Icons.error),
                          ),
                        )
                      : Icon(
                          Icons.person,
                          size: 50,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.white),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const EditProfileScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatsSection(user) {
    final stats = user.statistics ?? {};
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTheme.gradientText(
              'Study Statistics',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AnimatedCard(
                    child: _buildStatCard(
                      'Study Streak',
                      '${stats['currentStreak'] ?? 0} days',
                      Icons.local_fire_department,
                      AppTheme.warningColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedCard(
                    child: _buildStatCard(
                      'Total XP',
                      '${stats['totalXP'] ?? 0}',
                      Icons.stars,
                      AppTheme.accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AnimatedCard(
                    child: _buildStatCard(
                      'Cards Studied',
                      '${stats['cardsStudied'] ?? 0}',
                      Icons.school,
                      AppTheme.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedCard(
                    child: _buildStatCard(
                      'Exams Taken',
                      '${stats['examsTaken'] ?? 0}',
                      Icons.quiz,
                      AppTheme.secondaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: glassTextStyle(
              Theme.of(context).textTheme.headlineSmall,
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: glassTextStyle(
              Theme.of(context).textTheme.bodySmall,
              color: Colors.white.withValues(alpha: 0.8),
              shadowOpacity: 0.2,
              shadowBlur: 2,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTheme.gradientText(
              'Quick Actions',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AnimatedCard(
                    child: _buildActionButton(
                      'Study Stats',
                      Icons.analytics,
                      AppTheme.primaryColor,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StudyStatsScreen(),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedCard(
                    child: _buildActionButton(
                      'Achievements',
                      Icons.emoji_events,
                      AppTheme.warningColor,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AchievementsScreen(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 32),
            const SizedBox(height: 8),
            Text(
              title,
              style: glassTextStyle(
                Theme.of(context).textTheme.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSection() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTheme.gradientText(
              'Settings',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSettingsTile(
                    'Battle Statistics',
                    Icons.bar_chart,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BattleStatisticsScreen(),
                      ),
                    ),
                  ),
                  Divider(
                      height: 1, color: Colors.white.withValues(alpha: 0.2)),
                  _buildSettingsTile(
                    'Privacy Settings',
                    Icons.privacy_tip,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PrivacySettingsScreen(),
                      ),
                    ),
                  ),
                  Divider(
                      height: 1, color: Colors.white.withValues(alpha: 0.2)),
                  _buildSettingsTile(
                    'Help & Support',
                    Icons.help,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HelpSupportScreen(),
                      ),
                    ),
                  ),
                  Divider(
                      height: 1, color: Colors.white.withValues(alpha: 0.2)),
                  _buildSettingsTile(
                    'Sign Out',
                    Icons.logout,
                    () => _showSignOutDialog(),
                    isDestructive: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTile(String title, IconData icon, VoidCallback onTap,
      {bool isDestructive = false}) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? AppTheme.errorColor : Colors.white,
      ),
      title: Text(
        title,
        style: glassTextStyle(
          Theme.of(context).textTheme.bodyLarge!,
          color: isDestructive ? AppTheme.errorColor : Colors.white,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: Colors.white.withValues(alpha: 0.7),
      ),
      onTap: onTap,
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            size: 64,
            color: AppTheme.errorColor,
          ),
          const SizedBox(height: 16),
          Text(
            'Failed to load profile',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please try again later',
            style: glassTextStyle(
              Theme.of(context).textTheme.bodyMedium!,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              final auth = context.read<AuthProvider>();
              if (auth.user != null) {
                context.read<UserProvider>().loadUser(auth.user!.id);
              }
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<AuthProvider>().signOut();
              AppRouter.pushNamedAndRemoveUntil(context, AppRouter.loginRoute);
            },
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.errorColor,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  Widget _buildXPSection(user) {
    final stats = user.statistics ?? {};
    final totalXP = stats['totalXP'] ?? 0;
    final currentLevel = _calculateLevel(totalXP);
    final xpForCurrentLevel = _getXPForLevel(currentLevel);
    final xpForNextLevel = _getXPForLevel(currentLevel + 1);
    final currentLevelXP = totalXP - xpForCurrentLevel;
    final xpNeeded = xpForNextLevel - xpForCurrentLevel;
    final progress = (currentLevelXP / xpNeeded).clamp(0.0, 1.0);

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AnimatedCard(
          child: GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppTheme.gradientText(
                            'Level $currentLevel',
                            style: ResponsiveTypography.headline2(context),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$totalXP XP',
                            style: ResponsiveTypography.body1(context).copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppTheme.primaryColor.withValues(alpha: 0.4),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.stars,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Level ${currentLevel + 1}',
                            style:
                                ResponsiveTypography.caption1(context).copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${xpForNextLevel - totalXP} XP to go',
                            style:
                                ResponsiveTypography.caption1(context).copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 12,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppTheme.accentColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: Text(
                          '${(progress * 100).toInt()}% complete',
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  int _calculateLevel(int xp) {
    // Simple level formula: level = floor(sqrt(XP / 100))
    return (sqrt(xp / 100)).floor() + 1;
  }

  int _getXPForLevel(int level) {
    // XP required to reach a level: XP = 100 * (level - 1)^2
    return 100 * (level - 1) * (level - 1);
  }

  Widget _buildAchievementsPreview(user) {
    // Sample achievements - in production, fetch from user's actual achievements
    final achievements = [
      {
        'icon': Icons.emoji_events,
        'name': 'First Steps',
        'color': AppTheme.warningColor,
        'unlocked': true
      },
      {
        'icon': Icons.local_fire_department,
        'name': '7-Day Streak',
        'color': Colors.orange,
        'unlocked': true
      },
      {
        'icon': Icons.school,
        'name': 'Scholar',
        'color': AppTheme.primaryColor,
        'unlocked': true
      },
      {
        'icon': Icons.star,
        'name': 'Perfect Score',
        'color': Colors.amber,
        'unlocked': false
      },
    ];

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppTheme.gradientText(
                  'Achievements',
                  style: ResponsiveTypography.title1(context),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AchievementsScreen(),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.arrow_forward,
                    color: Colors.white.withValues(alpha: 0.8),
                    size: 18,
                  ),
                  label: Text(
                    'View All',
                    style: ResponsiveTypography.body2(context).copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedCard(
              child: GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: achievements.map((achievement) {
                      return _buildAchievementBadge(
                        achievement['icon'] as IconData,
                        achievement['name'] as String,
                        achievement['color'] as Color,
                        achievement['unlocked'] as bool,
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementBadge(
      IconData icon, String name, Color color, bool unlocked) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: unlocked
                ? LinearGradient(
                    colors: [color, color.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: unlocked ? null : Colors.white.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            boxShadow: unlocked
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 15,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            color:
                unlocked ? Colors.white : Colors.white.withValues(alpha: 0.3),
            size: 32,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 70,
          child: Text(
            name,
            style: ResponsiveTypography.caption1(context).copyWith(
              color: unlocked
                  ? Colors.white.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.5),
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
