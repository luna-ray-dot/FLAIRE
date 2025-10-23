import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui/floating_pill_navigation.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import '../../screens/study/study_screen.dart';
import '../../screens/ai_tutor/ai_tutor_main_screen.dart';
import '../../screens/battle/battle_main_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../language/language_selector_widget.dart';

/// Simplified Navigation System - 3 Main Tabs
/// Home | Learn | Profile
///
/// This reduces cognitive load and improves user experience
/// by organizing features logically rather than by function
class SimplifiedNavigation extends StatefulWidget {
  const SimplifiedNavigation({super.key});

  @override
  State<SimplifiedNavigation> createState() => _SimplifiedNavigationState();
}

class _SimplifiedNavigationState extends State<SimplifiedNavigation>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  late PageController _pageController;
  late AnimationController _fabAnimationController;
  late Animation<double> _fabAnimation;

  // Simplified 3-tab structure
  final List<NavigationTab> _tabs = [
    NavigationTab(
      route: AppRouter.dashboardRoute,
      icon: Icons.home_outlined,
      activeIcon: Icons.home,
      label: 'Home',
      color: AppTheme.primaryColor,
      screen: const DashboardScreen(),
    ),
    NavigationTab(
      route: AppRouter.studyRoute,
      icon: Icons.school_outlined,
      activeIcon: Icons.school,
      label: 'Learn',
      color: AppTheme.secondaryColor,
      screen: const LearnHubScreen(),
    ),
    NavigationTab(
      route: AppRouter.profileRoute,
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: 'Profile',
      color: AppTheme.accentColor,
      screen: const ProfileScreen(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _fabAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fabAnimationController,
      curve: Curves.easeInOut,
    ));
    _fabAnimationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fabAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          body: Stack(
            children: [
              // Main content with page view
              PageView(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                children: _tabs.map((tab) => tab.screen).toList(),
              ),

              // Floating Action Button for quick actions
              Positioned(
                bottom: 100, // Above navigation
                right: 20,
                child: AnimatedBuilder(
                  animation: _fabAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _fabAnimation.value,
                      child: FloatingActionButton.extended(
                        onPressed: _showQuickActions,
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 8,
                        icon: const Icon(Icons.add),
                        label: const Text('Quick Actions'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: FloatingPillNavigation(
            currentIndex: _currentIndex,
            onIndexChanged: _onBottomNavTap,
            items: _tabs
                .map((tab) => FloatingPillNavigationItem(
                      icon: tab.icon,
                      activeIcon: tab.activeIcon,
                      label: tab.label,
                      color: tab.color,
                      badgeCount: _getBadgeCount(tab.route),
                    ))
                .toList(),
          ),
        );
      },
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _onBottomNavTap(int index) {
    setState(() {
      _currentIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _showQuickActions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => const QuickActionsSheet(),
    );
  }

  int? _getBadgeCount(String route) {
    // Add badge logic based on notifications, new features, etc.
    switch (route) {
      case AppRouter.dashboardRoute:
        return 0; // Could show notification count
      case AppRouter.studyRoute:
        return 0; // Could show new study recommendations
      case AppRouter.profileRoute:
        return 0; // Could show achievement notifications
      default:
        return null;
    }
  }
}

/// Navigation tab data model
class NavigationTab {
  final String route;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Color color;
  final Widget screen;

  const NavigationTab({
    required this.route,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.color,
    required this.screen,
  });
}

/// Learn Hub Screen - Combines Study, AI Tutor, Battle, and Exams
class LearnHubScreen extends StatefulWidget {
  const LearnHubScreen({super.key});

  @override
  State<LearnHubScreen> createState() => _LearnHubScreenState();
}

class _LearnHubScreenState extends State<LearnHubScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Learn',
          style: AppTheme.headline4.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: const [
          // Language selector in app bar
          LanguageAppBarIndicator(),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: const [
            Tab(
              icon: Icon(Icons.school),
              text: 'Study',
            ),
            Tab(
              icon: Icon(Icons.psychology),
              text: 'AI Tutor',
            ),
            Tab(
              icon: Icon(Icons.sports_esports),
              text: 'Battle',
            ),
            Tab(
              icon: Icon(Icons.quiz),
              text: 'Exams',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          StudyScreen(),
          AITutorMainScreen(),
          BattleMainScreen(),
          ExamsScreen(),
        ],
      ),
    );
  }
}

/// Quick Actions Bottom Sheet
class QuickActionsSheet extends StatelessWidget {
  const QuickActionsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          const SizedBox(height: 20),

          // Title
          Text(
            'Quick Actions',
            style: AppTheme.headline5.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          // Quick Actions Grid
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GridView.count(
              shrinkWrap: true,
              crossAxisCount: 2,
              childAspectRatio: 1.5,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _buildQuickActionCard(
                  context,
                  'Start Study Session',
                  Icons.play_circle_outline,
                  AppTheme.primaryColor,
                  () => _navigateToStudy(context),
                ),
                _buildQuickActionCard(
                  context,
                  'Ask AI Tutor',
                  Icons.psychology_outlined,
                  AppTheme.secondaryColor,
                  () => _navigateToAITutor(context),
                ),
                _buildQuickActionCard(
                  context,
                  'Join Battle',
                  Icons.sports_esports_outlined,
                  AppTheme.accentColor,
                  () => _navigateToBattle(context),
                ),
                _buildQuickActionCard(
                  context,
                  'Take Exam',
                  Icons.quiz_outlined,
                  AppTheme.successColor,
                  () => _navigateToExams(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: color,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppTheme.bodyMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToStudy(BuildContext context) {
    Navigator.pop(context);
    // Navigate to study screen
  }

  void _navigateToAITutor(BuildContext context) {
    Navigator.pop(context);
    // Navigate to AI tutor screen
  }

  void _navigateToBattle(BuildContext context) {
    Navigator.pop(context);
    // Navigate to battle screen
  }

  void _navigateToExams(BuildContext context) {
    Navigator.pop(context);
    // Navigate to exams screen
  }
}

// Placeholder for ExamsScreen - you'll need to create this
class ExamsScreen extends StatelessWidget {
  const ExamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('Exams Screen - To be implemented'),
    );
  }
}
