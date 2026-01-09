// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';
import '../../theme/app_theme.dart';
import '../../providers/user_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import 'edit_profile_screen.dart';
import 'study_stats_screen.dart';
import '../achievements/achievements_screen.dart';
import '../battle_statistics_screen.dart';
import '../settings/privacy_settings_screen.dart'; // Moved to settings folder
import 'help_support_screen.dart';
import '../analytics/creator_analytics_dashboard_screen.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import '../../widgets/journal/floating_journal_button.dart';
import '../../widgets/gamification/gamification_dashboard.dart';
import '../../l10n/app_localizations.dart';
import '../../services/haptic_feedback_service.dart';
import '../../services/sound_service.dart';
import '../../widgets/notifications/in_app_notification_overlay.dart';
import '../../widgets/profile/profile_badge_widget.dart';
import '../../providers/achievement_provider.dart';
import 'theme_selector_screen.dart';
import '../../services/profile_theme_service.dart';
import '../../services/daily_stats_service.dart';
import '../../models/profile_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // 🎯 A+ FOCUS MODE
  bool _focusModeEnabled = false;
  DateTime? _focusModeEndTime;

  // 🎯 A+ DAILY GOALS (Now with real-time tracking! ✅)
  final DailyStatsService _statsService = DailyStatsService();
  StreamSubscription<int>? _dailyCardSubscription;
  int _dailyCardGoal = 50;
  int _cardsCompletedToday = 0; // ✅ Now updated from real-time service

  // 🎨 PROFILE THEME
  ProfileTheme? _profileTheme;
  final ProfileThemeService _themeService = ProfileThemeService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<UserProvider>().loadUser(auth.user!.id);
        _loadProfileTheme(auth.user!.id);
        _loadDailyStats(auth.user!.id); // ✅ Load real-time daily stats
      }
    });
  }

  @override
  void dispose() {
    // ✅ Cancel daily stats subscription to prevent memory leaks
    _dailyCardSubscription?.cancel();
    super.dispose();
  }

  // ✅ NEW: Load daily stats from Firestore in real-time
  Future<void> _loadDailyStats(String userId) async {
    try {
      // Load daily goal from user preferences
      final goal = await _statsService.getDailyGoal(userId);
      if (mounted) {
        setState(() {
          _dailyCardGoal = goal;
        });
      }

      // Listen to daily card count in real-time
      _dailyCardSubscription?.cancel();
      _dailyCardSubscription =
          _statsService.listenToDailyCardCount(userId).listen((count) {
        if (mounted) {
          setState(() {
            _cardsCompletedToday = count;
          });

          // Check if goal reached and update streak
          if (count >= _dailyCardGoal) {
            _statsService.updateStreak(userId);
            // Show celebration notification (only once per day)
            if (count == _dailyCardGoal) {
              InAppNotificationOverlay().showSuccess(
                context,
                title: '🎉 Daily Goal Reached!',
                message: 'You completed $_dailyCardGoal cards today!',
              );
              SoundService().playSessionComplete(); // Celebrate goal completion
              HapticFeedbackService().buttonPress();
            }
          }
        }
      });
    } catch (e) {
      // Use default values if loading fails
      setState(() {
        _dailyCardGoal = 50;
        _cardsCompletedToday = 0;
      });
    }
  }

  Future<void> _loadProfileTheme(String userId) async {
    try {
      final theme = await _themeService.getUserTheme(userId);
      setState(() {
        _profileTheme = theme ?? ProfileTheme.predefinedThemes.first;
      });
    } catch (e) {
      // Use default theme if loading fails
      setState(() {
        _profileTheme = ProfileTheme.predefinedThemes.first;
      });
    }
  }

  // 🎯 A+ FOCUS MODE TOGGLE
  void _toggleFocusMode() {
    HapticFeedbackService().buttonPress();

    if (_focusModeEnabled) {
      // End focus mode
      setState(() {
        _focusModeEnabled = false;
        _focusModeEndTime = null;
      });
      SoundService().playSessionComplete(); // Focus mode end
      InAppNotificationOverlay().showInfo(
        context,
        title: '🎯 Focus Mode Ended',
        message: 'Great study session!',
      );
    } else {
      // Start focus mode - show duration options
      _showFocusModeSheet();
    }
  }

  void _showFocusModeSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎯 Focus Mode',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              'Block distractions and study without interruptions',
              style: TextStyle(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Duration options
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildFocusDurationOption(ctx, '25 min', 25),
                _buildFocusDurationOption(ctx, '45 min', 45),
                _buildFocusDurationOption(ctx, '60 min', 60),
              ],
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF7B1FA2).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                children: [
                  Text('✨ Focus Mode Benefits:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('• Notifications silenced'),
                  Text('• 2x XP bonus while active'),
                  Text('• Distraction-free interface'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFocusDurationOption(
      BuildContext ctx, String label, int minutes) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(ctx);
        _startFocusMode(minutes);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7B1FA2), Color(0xFFE91E63)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  void _startFocusMode(int minutes) {
    setState(() {
      _focusModeEnabled = true;
      _focusModeEndTime = DateTime.now().add(Duration(minutes: minutes));
    });

    HapticFeedbackService().success();
    SoundService().playSessionStart(); // Focus mode start

    InAppNotificationOverlay().showSuccess(
      context,
      title: '🎯 Focus Mode Started!',
      message: '$minutes minutes of distraction-free study',
    );
  }

  // 🎯 A+ DAILY GOAL EDITOR
  void _showGoalEditor() {
    HapticFeedbackService().buttonPress();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Text('🎯 '),
            Text('Daily Card Goal'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('How many cards do you want to review per day?'),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () {
                    if (_dailyCardGoal > 10) {
                      setState(() => _dailyCardGoal -= 10);
                      Navigator.pop(ctx);
                      _showGoalEditor(); // Refresh
                    }
                  },
                  icon: const Icon(Icons.remove_circle, size: 32),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7B1FA2).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$_dailyCardGoal',
                    style: const TextStyle(
                        fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    if (_dailyCardGoal < 200) {
                      setState(() => _dailyCardGoal += 10);
                      Navigator.pop(ctx);
                      _showGoalEditor(); // Refresh
                    }
                  },
                  icon: const Icon(Icons.add_circle, size: 32),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              SoundService().playProfileUpdated(); // Goal set
              InAppNotificationOverlay().showSuccess(
                context,
                title: '🎯 Goal Updated!',
                message: 'Review $_dailyCardGoal cards daily',
              );
            },
            child: const Text('Save Goal'),
          ),
        ],
      ),
    );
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
              gradient: _profileTheme?.backgroundGradient ??
                  gradientProvider.currentGradient,
              color: _profileTheme?.backgroundGradient == null
                  ? _profileTheme?.backgroundColor
                  : null,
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
      backgroundColor: _profileTheme?.primaryColor ?? AppTheme.primaryColor,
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
                _profileTheme?.primaryColor ?? AppTheme.primaryColor,
                (_profileTheme?.secondaryColor ?? AppTheme.primaryColor)
                    .withValues(alpha: 0.8),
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
    final l10n = AppLocalizations.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTheme.gradientText(
              l10n?.studyStatistics ?? 'Study Statistics',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AnimatedCard(
                    child: _buildStatCard(
                      l10n?.studyStreak ?? 'Study Streak',
                      '${stats['currentStreak'] ?? 0} ${l10n?.days ?? 'days'}',
                      Icons.local_fire_department,
                      AppTheme.warningColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedCard(
                    child: _buildStatCard(
                      l10n?.totalXP ?? 'Total XP',
                      '${stats['totalXP'] ?? 0}',
                      Icons.stars,
                      _profileTheme?.accentColor ?? AppTheme.accentColor,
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
                      l10n?.cardsStudied ?? 'Cards Studied',
                      '${stats['cardsStudied'] ?? 0}',
                      Icons.school,
                      _profileTheme?.primaryColor ?? AppTheme.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedCard(
                    child: _buildStatCard(
                      l10n?.examsTaken ?? 'Exams Taken',
                      '${stats['examsTaken'] ?? 0}',
                      Icons.quiz,
                      _profileTheme?.secondaryColor ?? AppTheme.secondaryColor,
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
    final l10n = AppLocalizations.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTheme.gradientText(
              l10n?.quickActions ?? 'Quick Actions',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),

            // 🎯 A+ FOCUS MODE BANNER
            if (_focusModeEnabled)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7B1FA2), Color(0xFFE91E63)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Text('🎯', style: TextStyle(fontSize: 32)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Focus Mode Active',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'Ends at ${_focusModeEndTime != null ? _formatFocusTime(_focusModeEndTime!) : ""}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _toggleFocusMode,
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                      ),
                      child: const Text('End',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),

            // 🎯 A+ DAILY GOAL PROGRESS
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: InkWell(
                onTap: _showGoalEditor,
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 50,
                          height: 50,
                          child: CircularProgressIndicator(
                            value: _cardsCompletedToday / _dailyCardGoal,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.2),
                            valueColor:
                                const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                            strokeWidth: 5,
                          ),
                        ),
                        Text(
                          '${((_cardsCompletedToday / _dailyCardGoal) * 100).round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Daily Goal',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '$_cardsCompletedToday / $_dailyCardGoal cards',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.edit, color: Colors.white54, size: 20),
                  ],
                ),
              ),
            ),

            Row(
              children: [
                Expanded(
                  child: AnimatedCard(
                    child: _buildActionButton(
                      l10n?.studyStats ?? 'Study Stats',
                      Icons.analytics,
                      _profileTheme?.primaryColor ?? AppTheme.primaryColor,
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
                      l10n?.achievements ?? 'Achievements',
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
            const SizedBox(height: 12),

            // 🎯 A+ ROW 2 - Focus Mode and Battle Stats
            Row(
              children: [
                Expanded(
                  child: AnimatedCard(
                    child: _buildActionButton(
                      _focusModeEnabled ? 'Focus ON' : 'Focus Mode',
                      _focusModeEnabled ? Icons.timer : Icons.timer_outlined,
                      _focusModeEnabled
                          ? const Color(0xFFE91E63)
                          : const Color(0xFF7B1FA2),
                      _toggleFocusMode,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedCard(
                    child: _buildActionButton(
                      'Battle Stats',
                      Icons.sports_esports,
                      const Color(0xFF2196F3),
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BattleStatisticsScreen(),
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

  String _formatFocusTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  Widget _buildActionButton(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: () {
        HapticFeedbackService().buttonPress();
        onTap();
      },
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
    final l10n = AppLocalizations.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTheme.gradientText(
              l10n?.settings ?? 'Settings',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSettingsTile(
                    '🎨 Profile Themes',
                    Icons.palette,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ThemeSelectorScreen(),
                      ),
                    ),
                  ),
                  Divider(
                      height: 1, color: Colors.white.withValues(alpha: 0.2)),
                  _buildSettingsTile(
                    l10n?.battleStatistics ?? 'Battle Statistics',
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
                    l10n?.privacySettings ?? 'Privacy Settings',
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
                    '📊 Creator Analytics',
                    Icons.analytics_outlined,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const CreatorAnalyticsDashboardScreen(),
                      ),
                    ),
                  ),
                  Divider(
                      height: 1, color: Colors.white.withValues(alpha: 0.2)),
                  _buildSettingsTile(
                    l10n?.helpSupport ?? 'Help & Support',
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
                    l10n?.signOut ?? 'Sign Out',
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
      onTap: () {
        HapticFeedbackService().selectionClick();
        onTap();
      },
    );
  }

  Widget _buildErrorState() {
    final l10n = AppLocalizations.of(context);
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
            l10n?.failedToLoadProfile ?? 'Failed to load profile',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n?.pleaseTryAgainLater ?? 'Please try again later',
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
            child: Text(l10n?.retry ?? 'Retry'),
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog() {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.signOut ?? 'Sign Out'),
        content: Text(
            l10n?.areYouSureSignOut ?? 'Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'Cancel'),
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
            child: Text(l10n?.signOut ?? 'Sign Out'),
          ),
        ],
      ),
    );
  }

  Widget _buildXPSection(user) {
    // Use the comprehensive Gamification Dashboard (non-compact mode)
    return const SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: GamificationDashboard(isCompact: false),
      ),
    );
  }

  Widget _buildAchievementsPreview(user) {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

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
                  'Badges',
                  style: ResponsiveTypography.title1(context),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(
                        context, AppRouter.badgeCollectionRoute);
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
            // Badge Showcase
            Consumer<AchievementProvider>(
              builder: (context, achievementProvider, child) {
                // Load achievements if not already loaded
                if (achievementProvider.allAchievements.isEmpty &&
                    !achievementProvider.isLoading) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    achievementProvider.loadUserAchievements(userId);
                  });
                }

                if (achievementProvider.isLoading) {
                  return const AnimatedCard(
                    child: GlassCard(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ),
                    ),
                  );
                }

                final earnedBadges = achievementProvider.earnedAchievements;

                if (earnedBadges.isEmpty) {
                  return AnimatedCard(
                    child: GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.workspace_premium_outlined,
                                size: 48,
                                color: Colors.white.withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No badges yet',
                                style: ResponsiveTypography.body1(context)
                                    .copyWith(
                                  color: Colors.white.withValues(alpha: 0.7),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Start studying to earn badges!',
                                style: ResponsiveTypography.caption1(context)
                                    .copyWith(
                                  color: Colors.white.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }

                // Display badge showcase
                return AnimatedCard(
                  child: GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ProfileBadgeShowcase(
                        achievements: earnedBadges,
                        onViewAll: () {
                          Navigator.pushNamed(
                              context, AppRouter.badgeCollectionRoute);
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
