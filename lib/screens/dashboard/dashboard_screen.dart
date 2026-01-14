// ignore_for_file: duplicate_import
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../../navigation/app_router.dart';
import '../../services/dashboard_2_service.dart';
import '../../services/analytics_service.dart';
import '../../models/dashboard_widget_data.dart';
import '../../widgets/dashboard/mastery_visualization_widget.dart';
import '../../widgets/dashboard/subject_xp_widget.dart';
import '../../widgets/dashboard/weak_spot_alert_widget.dart';
import '../../widgets/dashboard/battle_suggestion_widget.dart';
import '../../widgets/dashboard/friend_activity_feed_widget.dart';
import '../../widgets/dashboard/xp_decay_warning_widget.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../widgets/journal/floating_journal_button.dart';
import '../../widgets/gamification/gamification_dashboard.dart';
import '../../widgets/observer/view_only_mode_widgets.dart';
import '../../utils/logger.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../marketplace/my_earnings_screen.dart';
import '../marketplace/publish_note_screen.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/study/review_forecast_widget.dart';
import '../../services/flashcards_service.dart' hide Flashcard;
import '../../core/services/service_registry.dart';
import '../../widgets/dashboard/daily_goals_widget.dart';
import '../../widgets/dashboard/continue_studying_widget.dart';
import '../../widgets/dashboard/heatmap_calendar_widget.dart';
import '../../widgets/dashboard/streak_freeze_widget.dart';
import '../../widgets/dashboard/league_standings_widget.dart';
import '../../widgets/dashboard/upcoming_exams_card.dart';
import '../../widgets/notification_bell_icon.dart';
import '../../services/sleep_scheduler_service.dart';

/// Main Dashboard Screen - Enterprise QOP Dashboard with Real-Time Mastery, AI Insights, and Social Features
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _dashboardService = Dashboard2Service();
  final _analytics = AnalyticsService();
  final _sleepSchedulerService = SleepSchedulerService();
  bool _isLoading = true;
  bool _isCheckingSubscription = true;
  // ignore: unused_field - tracks refresh state for UI smoothness
  bool _isRefreshing = false;
  Map<String, dynamic>? _dashboardData;
  String? _error;

  // Scroll controller for better scroll control
  final ScrollController _scrollController = ScrollController();

  // Cached futures to prevent re-execution on rebuild
  Future<List<OptimalStudyWindow>>? _studyWindowsFuture;
  Future<List<StudyHabit>>? _habitTrackerFuture;
  Future<ContextState>? _contextStateFuture;
  Future<List<MicroSession>>? _microSessionsFuture;

  // Performance tracking
  DateTime? _loadStartTime;
  int _widgetRenderCount = 0;

  // Quantum Scheduler State (for future caching)
  // ignore: unused_field
  ContextState? _currentContext;
  // ignore: unused_field
  List<MicroSession>? _microSessions;
  // ignore: unused_field
  List<StudyHabit>? _studyHabits;

  @override
  void initState() {
    super.initState();
    _trackScreenView();
    _initializeFutures();
    _initializeSubscription();
  }

  /// Initialize cached futures to prevent re-execution on rebuild
  void _initializeFutures() {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user != null) {
      _studyWindowsFuture = _sleepSchedulerService.getOptimalStudyTimes(
        userId: user.uid,
        courseId: 'default',
      );
      _contextStateFuture = _sleepSchedulerService.getCurrentContext(user.uid);
      _microSessionsFuture =
          _sleepSchedulerService.generateMicroSessions(user.uid);
      _habitTrackerFuture = _sleepSchedulerService.getStudyHabits(user.uid);
    }
  }

  /// Track dashboard screen view
  void _trackScreenView() {
    _analytics.logEvent(
      eventName: 'screen_view',
      parameters: {
        'screen_name': 'DashboardScreen',
        'screen_class': 'DashboardScreen',
      },
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    // Track session duration
    if (_loadStartTime != null) {
      final sessionDuration = DateTime.now().difference(_loadStartTime!);
      _analytics.logEvent(
        eventName: 'dashboard_session_end',
        parameters: {
          'session_duration_seconds': sessionDuration.inSeconds,
          'widgets_rendered': _widgetRenderCount,
        },
      );
    }
    super.dispose();
  }

  Future<void> _initializeSubscription() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) {
      // User not logged in, redirect to login
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
      }
      return;
    }

    // Skip subscription checks - allow free access in testing mode
    if (mounted) {
      setState(() {
        _isCheckingSubscription = false;
      });
    }

    // Load dashboard data after subscription check
    await _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    _loadStartTime = DateTime.now();

    // Don't reset loading state if we already have data (prevents glitch on refresh)
    final bool isRefreshing = _dashboardData != null;

    try {
      // Re-initialize cached futures on refresh
      _initializeFutures();

      // ✅ FIX: Always use setState() for proper state management during refresh
      setState(() {
        if (isRefreshing) {
          _isRefreshing = true;
        } else {
          _isLoading = true;
          _error = null;
        }
      });

      final user = firebase_auth.FirebaseAuth.instance.currentUser;
      if (user == null) {
        _isRefreshing = false;
        Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
        return;
      }

      // Load dashboard data using Dashboard2Service
      final data = await _dashboardService.getDashboardData(user.uid);

      // Calculate load time
      final loadDuration = DateTime.now().difference(_loadStartTime!);
      Logger.info('Dashboard loaded in ${loadDuration.inMilliseconds}ms');

      // Track performance
      _analytics.logEvent(
        eventName: 'dashboard_load_complete',
        parameters: {
          'load_time_ms': loadDuration.inMilliseconds,
          'user_id': user.uid,
        },
      );

      if (mounted) {
        setState(() {
          _dashboardData = data;
          _isLoading = false;
          _isRefreshing = false;
          _error = null;
          _widgetRenderCount = 0; // Reset counter
        });
      }
    } catch (e) {
      Logger.error('Dashboard load error: $e');

      // Track error
      _analytics.logEvent(
        eventName: 'dashboard_load_error',
        parameters: {
          'error': e.toString(),
        },
      );

      if (mounted) {
        _isRefreshing = false;
        // If we have cached data, keep showing it but log the error
        if (_dashboardData != null) {
          // Just log the error, don't show error state
          Logger.warning('Dashboard refresh failed, keeping cached data');
        } else {
          // Only show error if we have no data at all
          setState(() {
            _error = e.toString();
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🚀 OPTIMIZATION: Show cached data immediately while loading fresh data
    if (_isCheckingSubscription) {
      return _buildSkeletonLoader(context);
    }

    if (_isLoading && _dashboardData == null) {
      return _buildSkeletonLoader(context);
    }

    return Stack(
      children: [
        // Fixed background wrapped in RepaintBoundary to prevent unnecessary repaints
        RepaintBoundary(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  Theme.of(context)
                      .colorScheme
                      .secondary
                      .withValues(alpha: 0.1),
                  Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                ],
              ),
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: RefreshIndicator(
            onRefresh: _loadDashboardData,
            backgroundColor: Colors.white,
            color: Theme.of(context).colorScheme.primary,
            child: CustomScrollView(
              controller: _scrollController,
              // Use BouncingScrollPhysics to prevent scroll glitches
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // App Bar
                SliverAppBar(
                  expandedHeight: 120,
                  floating: false,
                  pinned: true,
                  backgroundColor: Colors.black.withValues(alpha: 0.3),
                  leading: IconButton(
                    icon: const Icon(Icons.menu, color: Colors.white),
                    tooltip: 'All Features',
                    onPressed: () {
                      AppRouter.pushNamed(context, AppRouter.allFeaturesRoute);
                    },
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      'Dashboard',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    background: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.2),
                            Theme.of(context)
                                .colorScheme
                                .secondary
                                .withValues(alpha: 0.2),
                          ],
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    // Notifications
                    const NotificationBellIcon(),
                    // Settings
                    IconButton(
                      icon: const Icon(Icons.settings_outlined,
                          color: Colors.white),
                      onPressed: () {
                        AppRouter.pushNamed(context, AppRouter.settingsRoute);
                      },
                    ),
                  ],
                ),

                // Observer Mode Banner
                const SliverToBoxAdapter(
                  child: ViewOnlyModeBanner(),
                ),

                // Dashboard Content
                if (_error != null)
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.red, size: 64),
                          const SizedBox(height: 16),
                          Text(
                            AppLocalizations.of(context)
                                    ?.errorLoadingDashboard ??
                                'Error loading dashboard',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 18),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 14),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: _loadDashboardData,
                            child: Text(
                                AppLocalizations.of(context)?.tryAgain ??
                                    'Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 16),

                      // === NEW: DAILY GOALS & CONTINUE STUDYING (A+ TOP PRIORITY) ===
                      Container(
                        key: const ValueKey('daily_goals_container'),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: const DailyGoalsWidget(
                            key: ValueKey('daily_goals')),
                      ),

                      Container(
                        key: const ValueKey('continue_studying_container'),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: const ContinueStudyingWidget(
                            key: ValueKey('continue_studying')),
                      ),

                      // === 🚀 QUANTUM ADAPTIVE SCHEDULER - CONTEXT-AWARE FEATURES ===
                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('quantum_context_card'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: _buildQuantumContextCard(),
                        ),
                      ),

                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('micro_sessions_row'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: _buildMicroSessionActions(),
                        ),
                      ),

                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('habit_tracker_card'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: _buildHabitTrackerCard(),
                        ),
                      ),

                      // === NEW: STREAK FREEZE (A+ FEATURE) ===
                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('streak_freeze_container'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: const StreakFreezeWidget(
                              key: ValueKey('streak_freeze')),
                        ),
                      ),

                      // === NEW: LEAGUE STANDINGS (A+ FEATURE) ===
                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('league_standings_container'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: const LeagueStandingsWidget(
                              key: ValueKey('league_standings')),
                        ),
                      ),

                      // === NEW: UPCOMING EXAMS & SATURDAY SCHEDULE (CORE FEATURE) ===
                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('upcoming_exams_container'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: const UpcomingExamsCard(
                              key: ValueKey('upcoming_exams')),
                        ),
                      ),

                      // === NEW: GAMIFICATION DASHBOARD (TOP PRIORITY) ===
                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('gamification_container'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: const GamificationDashboard(
                              key: ValueKey('gamification_dashboard'),
                              isCompact: true),
                        ),
                      ),

                      // === NEW: OPTIMAL STUDY TIMES (REVOLUTIONARY LEARNING) ===
                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('optimal_study_times_container'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: _buildOptimalStudyTimesCard(),
                        ),
                      ),

                      // === NEW: QUICK ACCESS FEATURE CARDS ===
                      RepaintBoundary(
                        child: _buildQuickAccessFeatures(),
                      ),

                      const SizedBox(height: 16),

                      // === PRIORITY 1: XP DECAY WARNINGS (CRITICAL) ===
                      ..._buildXPDecayWarnings()
                          .map((widget) => RepaintBoundary(child: widget)),

                      // === PRIORITY 2: WEAK SPOT ALERTS (HIGH) ===
                      ..._buildWeakSpotAlerts()
                          .map((widget) => RepaintBoundary(child: widget)),

                      // === PRIORITY 3: MASTERY VISUALIZATION (CORE) ===
                      RepaintBoundary(
                        child: _buildMasteryVisualization(),
                      ),

                      const SizedBox(height: 16),

                      // === NEW: HEATMAP CALENDAR (A+ FEATURE) ===
                      RepaintBoundary(
                        child: Container(
                          key: const ValueKey('heatmap_container'),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: const HeatmapCalendarWidget(
                              key: ValueKey('heatmap_calendar')),
                        ),
                      ),

                      // === PRIORITY 3.5: REVIEW FORECAST & HEATMAP (A+ FEATURE) ===
                      RepaintBoundary(
                        child: _buildReviewForecast(),
                      ),

                      const SizedBox(height: 16),

                      // === PRIORITY 4: BATTLE SUGGESTIONS (HIGH) ===
                      ..._buildBattleSuggestions()
                          .map((widget) => RepaintBoundary(child: widget)),

                      // === PRIORITY 5: SUBJECT XP CARDS (MEDIUM) ===
                      ..._buildSubjectXPCards()
                          .map((widget) => RepaintBoundary(child: widget)),

                      const SizedBox(height: 16),

                      // === PRIORITY 6: FRIEND ACTIVITY (MEDIUM) ===
                      RepaintBoundary(
                        child: _buildFriendActivity(),
                      ),

                      const SizedBox(height: 16),

                      // === PRIORITY 7: MARKETPLACE EARNINGS (NEW) ===
                      RepaintBoundary(
                        child: _buildMarketplaceEarnings(),
                      ),

                      // Bottom padding for nav bar
                      const SizedBox(height: 100),
                    ]),
                  ),
              ],
            ),
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: RepaintBoundary(
            child: GlassmorphicBottomNav(
              currentRoute: AppRouter.dashboardRoute,
            ),
          ),
        ),
        // Floating Journal Button
        const FloatingJournalButton(),
      ],
    );
  }

  // === QUICK ACCESS FEATURE CARDS ===
  Widget _buildQuickAccessFeatures() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.grid_view_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Quick Access',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // Feature Cards Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              // === NEW: MOCK EXAM (REVOLUTIONARY LEARNING) ===
              _buildFeatureCard(
                icon: Icons.school_rounded,
                title: 'Mock Exam',
                description:
                    'Take AI-generated practice exams with instant feedback',
                gradientColors: [
                  Colors.red.shade500,
                  Colors.orange.shade400,
                ],
                iconColor: Colors.orangeAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_mock_exam_tapped');
                  AppRouter.pushNamed(context, AppRouter.examsRoute);
                },
              ),

              // Battle Card
              _buildFeatureCard(
                icon: Icons.sports_esports,
                title: 'Battle Arena',
                description:
                    'Challenge friends to knowledge battles using uploaded PDFs',
                gradientColors: [
                  Colors.deepPurple.shade400,
                  Colors.purple.shade300,
                ],
                iconColor: Colors.purpleAccent,
                onTap: () {
                  _analytics.logEvent(eventName: 'quick_access_battle_tapped');
                  AppRouter.pushNamed(context, AppRouter.battleMainRoute);
                },
              ),

              // Groups Card
              _buildFeatureCard(
                icon: Icons.groups_rounded,
                title: 'Study Groups',
                description:
                    'Join study groups, chat, and collaborate with peers',
                gradientColors: [
                  Colors.blue.shade400,
                  Colors.cyan.shade300,
                ],
                iconColor: Colors.cyanAccent,
                onTap: () {
                  _analytics.logEvent(eventName: 'quick_access_groups_tapped');
                  AppRouter.pushNamed(context, AppRouter.groupsRoute);
                },
              ),

              // Social/Friends Card
              _buildFeatureCard(
                icon: Icons.people_alt_rounded,
                title: 'Friends',
                description:
                    'Connect with friends, send requests & see activity',
                gradientColors: [
                  Colors.pink.shade400,
                  Colors.red.shade300,
                ],
                iconColor: Colors.pinkAccent,
                onTap: () {
                  _analytics.logEvent(eventName: 'quick_access_friends_tapped');
                  AppRouter.pushNamed(context, AppRouter.friendsRoute);
                },
              ),

              // Marketplace Card
              _buildFeatureCard(
                icon: Icons.store_mall_directory_rounded,
                title: 'Marketplace',
                description: 'Buy & sell study notes, earn from your content',
                gradientColors: [
                  Colors.amber.shade500,
                  Colors.orange.shade400,
                ],
                iconColor: Colors.amberAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_marketplace_tapped');
                  AppRouter.pushNamed(context, AppRouter.marketplaceRoute);
                },
              ),

              // AI Tutor Card
              _buildFeatureCard(
                icon: Icons.psychology_rounded,
                title: 'AI Tutor',
                description: 'Get instant help from Claude AI on any topic',
                gradientColors: [
                  Colors.teal.shade400,
                  Colors.green.shade300,
                ],
                iconColor: Colors.tealAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_ai_tutor_tapped');
                  AppRouter.pushNamed(context, AppRouter.aiTutorMainRoute);
                },
              ),

              // Recommendations Card - Personalized Content Discovery
              _buildFeatureCard(
                icon: Icons.auto_awesome,
                title: 'Recommendations',
                description: 'Discover content tailored to your interests',
                gradientColors: [
                  Colors.purple.shade500,
                  Colors.deepPurple.shade400,
                ],
                iconColor: Colors.purpleAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_recommendations_tapped');
                  AppRouter.pushNamed(context, AppRouter.recommendationsRoute);
                },
              ),

              // Flashcards Card
              _buildFeatureCard(
                icon: Icons.style_rounded,
                title: 'Flashcards',
                description: 'Create AI-powered flashcards from any document',
                gradientColors: [
                  Colors.indigo.shade400,
                  Colors.blue.shade300,
                ],
                iconColor: Colors.indigoAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_flashcards_tapped');
                  AppRouter.pushNamed(context, AppRouter.flashcardSessionRoute);
                },
              ),

              // Timetable Card
              _buildFeatureCard(
                icon: Icons.calendar_today_rounded,
                title: 'Timetable',
                description: 'View and manage your class schedule & exams',
                gradientColors: [
                  Colors.purple.shade400,
                  Colors.deepPurple.shade300,
                ],
                iconColor: Colors.purpleAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_timetable_tapped');
                  AppRouter.pushNamed(context, AppRouter.timetableRoute);
                },
              ),

              // Notifications Card
              _buildFeatureCard(
                icon: Icons.notifications_active_rounded,
                title: 'Notifications',
                description: 'View all notifications, invites & updates',
                gradientColors: [
                  Colors.pink.shade400,
                  Colors.red.shade300,
                ],
                iconColor: Colors.pinkAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_notifications_tapped');
                  AppRouter.pushNamed(
                      context, AppRouter.notificationsListRoute);
                },
              ),

              // AI Research Tools Card
              _buildFeatureCard(
                icon: Icons.science_rounded,
                title: 'AI Research',
                description: 'Advanced AI tools for research & analysis',
                gradientColors: [
                  Colors.cyan.shade400,
                  Colors.lightBlue.shade300,
                ],
                iconColor: Colors.cyanAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_research_tools_tapped');
                  AppRouter.pushNamed(context, AppRouter.researchToolsRoute);
                },
              ),

              // Knowledge Graph Card - A+ Feature
              _buildFeatureCard(
                icon: Icons.hub_outlined,
                title: 'Knowledge Graph',
                description: 'Visualize concept connections & learning paths',
                gradientColors: [
                  Colors.deepOrange.shade400,
                  Colors.orange.shade300,
                ],
                iconColor: Colors.orangeAccent,
                onTap: () {
                  _analytics.logEvent(
                      eventName: 'quick_access_knowledge_graph_tapped');
                  AppRouter.pushNamed(context, AppRouter.knowledgeGraphRoute);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build individual feature card with glassmorphic UI
  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
    required List<Color> gradientColors,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return RepaintBoundary(
      child: ClipRRect(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            // Make sure vertical drag gestures are still won by the parent scroll view.
            // InkWell cooperates with the gesture arena better than a bare GestureDetector
            // for taps inside a scrolling container.
            onTap: onTap,
            splashColor: Colors.white.withValues(alpha: 0.08),
            highlightColor: Colors.white.withValues(alpha: 0.04),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                    sigmaX: 8, sigmaY: 8), // Reduced blur for performance
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        gradientColors[0].withValues(alpha: 0.25),
                        gradientColors[1].withValues(alpha: 0.15),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: gradientColors[0].withValues(alpha: 0.2),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon with glow effect
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: iconColor.withValues(alpha: 0.3),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Icon(
                          icon,
                          color: iconColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Title
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // Description
                      Expanded(
                        child: Text(
                          description,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 11,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // === XP DECAY WARNINGS ===
  List<Widget> _buildXPDecayWarnings() {
    if (_dashboardData == null) return [];

    final warnings =
        _dashboardData!['xpDecayWarnings'] as List<Map<String, dynamic>>? ?? [];

    // Track rendering of critical widgets
    if (warnings.isNotEmpty) {
      _analytics.logEvent(
        eventName: 'dashboard_xp_decay_warnings_shown',
        parameters: {
          'warning_count': warnings.length,
        },
      );
    }

    return warnings.map((warning) {
      _widgetRenderCount++;
      final data = XPDecayWarningWidgetData(
        subject: warning['subject'] ?? '',
        reason: warning['reason'] ?? '',
        decayAmount: warning['decayAmount'] ?? 0,
        urgency: warning['urgency'] ?? 'medium',
        recommendation: warning['recommendation'] ?? '',
        daysUntilDecay: warning['daysUntilDecay'] ?? 0,
      );

      return XPDecayWarningWidget(
        data: data,
        onTakeAction: () {
          // Track action
          _analytics.logEvent(
            eventName: 'dashboard_xp_decay_action_taken',
            parameters: {
              'subject': warning['subject'],
              'urgency': warning['urgency'],
            },
          );
          // Navigate to study page for this subject
          AppRouter.pushNamed(context, '/study/${warning['subject']}');
        },
      );
    }).toList();
  }

  // === WEAK SPOT ALERTS ===
  List<Widget> _buildWeakSpotAlerts() {
    if (_dashboardData == null) return [];

    final weakSpots =
        (_dashboardData!['weakSpotAlerts'] as List<WeakSpotAlert>?) ?? [];

    // Track weak spot alerts shown
    if (weakSpots.isNotEmpty) {
      _analytics.logEvent(
        eventName: 'dashboard_weak_spots_shown',
        parameters: {
          'weak_spot_count': weakSpots.length,
          'critical_count':
              weakSpots.where((w) => w.urgency == 'critical').length,
        },
      );
    }

    return weakSpots.take(3).map((weakSpot) {
      _widgetRenderCount++;
      final data = WeakSpotAlertWidgetData(
        subject: weakSpot.subject,
        topic: weakSpot.topic,
        masteryLevel: weakSpot.masteryLevel,
        daysSinceReview: weakSpot.daysSinceReview,
        urgency: weakSpot.urgency,
        recommendation: _getWeakSpotRecommendation(weakSpot),
        hasDecayed: weakSpot.hasDecayed,
      );

      return WeakSpotAlertWidget(
        data: data,
        onReviewNow: () {
          // Track action
          _analytics.logEvent(
            eventName: 'dashboard_weak_spot_review_started',
            parameters: {
              'subject': weakSpot.subject,
              'topic': weakSpot.topic,
              'urgency': weakSpot.urgency,
            },
          );
          // Navigate to review for this topic
          AppRouter.pushNamed(
              context, '/review/${weakSpot.subject}/${weakSpot.topic}');
        },
      );
    }).toList();
  }

  // === OPTIMAL STUDY TIMES (REVOLUTIONARY LEARNING) ===
  Widget _buildOptimalStudyTimesCard() {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null || _studyWindowsFuture == null)
      return const SizedBox.shrink();

    return FutureBuilder<List<OptimalStudyWindow>>(
      future: _studyWindowsFuture, // ✅ Use cached future
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.indigo.shade600.withValues(alpha: 0.3),
                  Colors.purple.shade600.withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final studyWindows = snapshot.data!.take(3).toList();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.indigo.shade600.withValues(alpha: 0.3),
                Colors.purple.shade600.withValues(alpha: 0.2),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade400.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.wb_sunny,
                      color: Colors.orangeAccent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '⏰ Best Study Times Today',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Optimized for your energy levels',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade400.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.amber, size: 14),
                        SizedBox(width: 4),
                        Text(
                          'AI',
                          style: TextStyle(
                            color: Colors.amber,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Study Windows
              ...studyWindows.map((window) {
                // Format time strings
                String formatTime(int hour) {
                  final period = hour >= 12 ? 'PM' : 'AM';
                  final displayHour =
                      hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
                  return '$displayHour:00 $period';
                }

                final timeString =
                    '${formatTime(window.startHour)} - ${formatTime(window.endHour)}';

                // Priority color
                Color priorityColor;
                String priorityLabel;
                switch (window.priority) {
                  case WindowPriority.critical:
                    priorityColor = Colors.red;
                    priorityLabel = 'BEST';
                    break;
                  case WindowPriority.high:
                    priorityColor = Colors.orange;
                    priorityLabel = 'GOOD';
                    break;
                  case WindowPriority.medium:
                    priorityColor = Colors.yellow;
                    priorityLabel = 'OK';
                    break;
                  case WindowPriority.low:
                    priorityColor = Colors.grey;
                    priorityLabel = 'LOW';
                    break;
                }

                // Performance color (green for high, orange for medium)
                final performancePercent =
                    (window.expectedPerformance * 100).round();
                Color performanceColor = performancePercent >= 75
                    ? Colors.green
                    : performancePercent >= 60
                        ? Colors.lightGreen
                        : Colors.orange;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: priorityColor.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Time icon
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: performanceColor.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.access_time,
                              color: performanceColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Time
                          Expanded(
                            child: Text(
                              timeString,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          // Priority badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: priorityColor.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              priorityLabel,
                              style: TextStyle(
                                color: priorityColor,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Performance meter
                      Row(
                        children: [
                          Text(
                            'Performance: ',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13,
                            ),
                          ),
                          ...List.generate(
                            5,
                            (index) => Icon(
                              index < (window.expectedPerformance * 5).round()
                                  ? Icons.bolt
                                  : Icons.bolt_outlined,
                              color: performanceColor,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$performancePercent%',
                            style: TextStyle(
                              color: performanceColor,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Reason
                      Text(
                        window.reason,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              }).toList(),

              // Footer tip
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade400.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.amber.shade400.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lightbulb_outline,
                        color: Colors.amber, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Study during these times for maximum retention!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // === MASTERY VISUALIZATION ===
  Widget _buildMasteryVisualization() {
    if (_dashboardData == null) return const SizedBox.shrink();

    final snapshot = _dashboardData!['masterySnapshot'] as MasterySnapshot?;
    if (snapshot == null) return const SizedBox.shrink();

    _widgetRenderCount++;
    final data = MasteryWidgetData(
      overallMastery: snapshot.overallMastery,
      subjectMastery: snapshot.subjectMastery,
      improvingSubjects: snapshot.improvingSubjects,
      decliningSubjects: snapshot.decliningSubjects,
      lastUpdated: snapshot.timestamp,
    );

    return MasteryVisualizationWidget(
      data: data,
      onTap: () {
        // Track navigation to analytics
        _analytics.logEvent(
          eventName: 'dashboard_mastery_visualization_tapped',
          parameters: {
            'overall_mastery': snapshot.overallMastery,
          },
        );
        // Navigate to detailed analytics
        AppRouter.pushNamed(context, AppRouter.analyticsRoute);
      },
    );
  }

  // === REVIEW FORECAST & HEATMAP (A+ FEATURE) ===
  Widget _buildReviewForecast() {
    final scheduleItems = _loadFlashcardsForForecast();
    if (scheduleItems.isEmpty) {
      return const SizedBox.shrink();
    }

    _widgetRenderCount++;
    return ReviewForecastWidget(
      scheduleItems: scheduleItems,
      forecastDays: 14,
      onDateTapped: (date) {
        _analytics.logEvent(
          eventName: 'dashboard_review_forecast_day_tapped',
          parameters: {
            'date': date.toIso8601String(),
          },
        );
        // Navigate to study session for that date's due cards
        AppRouter.pushNamed(
          context,
          AppRouter.studyRoute,
          arguments: {'targetDate': date},
        );
      },
    );
  }

  List<ReviewScheduleItem> _loadFlashcardsForForecast() {
    try {
      final flashcardsService = ServiceRegistry().get<FlashcardsService>();
      final serviceFlashcards = flashcardsService.getAllFlashcards();

      // Convert to ReviewScheduleItem
      return serviceFlashcards
          .map((fc) => ReviewScheduleItem(
                id: fc.id,
                nextReviewDate: fc.nextReview ?? DateTime.now(),
              ))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // === BATTLE SUGGESTIONS ===
  List<Widget> _buildBattleSuggestions() {
    if (_dashboardData == null) return [];

    final suggestions =
        (_dashboardData!['battleSuggestions'] as List<BattleSuggestion>?) ?? [];

    return suggestions.take(2).map((suggestion) {
      _widgetRenderCount++;
      final data = BattleSuggestionWidgetData(
        subject: suggestion.subject,
        reason: suggestion.reason,
        targetTopics: suggestion.targetTopics,
        battleMode: suggestion.battleMode,
        estimatedXP: suggestion.estimatedXP,
        masteryImpact: suggestion.masteryImpact,
        difficulty: 'medium', // Default difficulty
      );

      return BattleSuggestionWidget(
        data: data,
        onStartBattle: () {
          // Track battle start from suggestion
          _analytics.logEvent(
            eventName: 'dashboard_battle_suggestion_started',
            parameters: {
              'subject': suggestion.subject,
              'battle_mode': suggestion.battleMode,
              'estimated_xp': suggestion.estimatedXP,
            },
          );
          // Navigate to battle creation with pre-filled data
          AppRouter.pushNamed(
            context,
            '/battle/create',
            arguments: {
              'subject': suggestion.subject,
              'topics': suggestion.targetTopics,
              'mode': suggestion.battleMode,
            },
          );
        },
      );
    }).toList();
  }

  // === SUBJECT XP CARDS ===
  List<Widget> _buildSubjectXPCards() {
    if (_dashboardData == null) return [];

    final snapshot = _dashboardData!['masterySnapshot'] as MasterySnapshot?;
    if (snapshot == null) return [];

    return snapshot.subjectMastery.entries.map((entry) {
      _widgetRenderCount++;
      final subject = entry.key;
      final mastery = entry.value;
      final xp = snapshot.subjectXP[subject] ?? 0;
      final level = snapshot.subjectLevels[subject] ?? 1;
      final xpForNext = SubjectXPWidgetData.calculateXPForLevel(level + 1);
      final progress = (xp % 1000) / 1000.0; // Progress to next level

      // Determine trend
      String trend = 'stable';
      if (snapshot.improvingSubjects.contains(subject)) {
        trend = 'up';
      } else if (snapshot.decliningSubjects.contains(subject)) {
        trend = 'down';
      }

      final data = SubjectXPWidgetData(
        subject: subject,
        currentXP: xp,
        level: level,
        xpForNextLevel: xpForNext,
        progress: progress,
        mastery: mastery,
        trend: trend,
      );

      return SubjectXPWidget(
        data: data,
        onTap: () {
          // Track subject card tap
          _analytics.logEvent(
            eventName: 'dashboard_subject_card_tapped',
            parameters: {
              'subject': subject,
              'level': level,
              'xp': xp,
              'mastery': mastery,
            },
          );
          // Navigate to subject details
          AppRouter.pushNamed(context, '/subject/$subject');
        },
      );
    }).toList();
  }

  // === FRIEND ACTIVITY ===
  Widget _buildFriendActivity() {
    if (_dashboardData == null) return const SizedBox.shrink();

    final activities =
        _dashboardData!['friendActivity'] as List<Map<String, dynamic>>? ?? [];

    final activityData = activities.map((activity) {
      return FriendActivityWidgetData(
        friendId: activity['friendId'] ?? '',
        friendUsername: activity['friendUsername'] ?? 'Unknown',
        friendAvatarUrl: activity['friendAvatarUrl'] ?? '',
        activityType: activity['type'] ?? 'unknown',
        description: activity['description'] ?? '',
        timestamp: activity['timestamp'] as DateTime? ?? DateTime.now(),
        metadata: activity['metadata'] as Map<String, dynamic>? ?? {},
      );
    }).toList();

    return FriendActivityFeedWidget(
      activities: activityData,
      onViewAll: () {
        // Track friend activity view
        _analytics.logEvent(
          eventName: 'dashboard_friend_activity_view_all',
          parameters: {
            'activity_count': activities.length,
          },
        );
        AppRouter.pushNamed(context, AppRouter.friendsRoute);
      },
    );
  }

  // === HELPER: Get weak spot recommendation ===
  String _getWeakSpotRecommendation(WeakSpotAlert weakSpot) {
    if (weakSpot.urgency == 'critical') {
      return 'Review immediately! This topic needs urgent attention.';
    } else if (weakSpot.urgency == 'high') {
      return 'Schedule a review session soon to prevent further decay.';
    } else {
      return 'Consider reviewing this topic when you have time.';
    }
  }

  // === MARKETPLACE EARNINGS WIDGET ===
  Widget _buildMarketplaceEarnings() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _loadMarketplaceEarnings(),
      builder: (context, snapshot) {
        // Don't show widget if no data or no earnings
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!;
        final totalEarnings = data['totalEarnings'] as int? ?? 0;
        final publishedNotes = data['publishedNotes'] as int? ?? 0;
        final totalUnlocks = data['totalUnlocks'] as int? ?? 0;

        // Don't show widget if user hasn't published anything
        if (publishedNotes == 0) {
          return const SizedBox.shrink();
        }

        return RepaintBoundary(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.amber.shade700.withValues(alpha: 0.15),
                        Colors.orange.shade600.withValues(alpha: 0.10),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.amber.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withValues(alpha: 0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.monetization_on,
                              color: Colors.amber,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Marketplace Earnings',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'From your published content',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Stats Row
                      Row(
                        children: [
                          // Total Earnings
                          Expanded(
                            child: _buildEarningStat(
                              '💰 Total Earned',
                              '$totalEarnings LP',
                              Colors.amber,
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Published Items
                          Expanded(
                            child: _buildEarningStat(
                              '📦 Published',
                              '$publishedNotes',
                              Colors.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Total Unlocks
                          Expanded(
                            child: _buildEarningStat(
                              '🔓 Unlocks',
                              '$totalUnlocks',
                              Colors.green,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                _analytics.logEvent(
                                  eventName:
                                      'dashboard_marketplace_view_earnings',
                                );
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const MyEarningsScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.analytics, size: 18),
                              label: const Text('View Earnings'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.amber.shade700,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                _analytics.logEvent(
                                  eventName: 'dashboard_marketplace_publish',
                                );
                                _showPublishOptions(context);
                              },
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Publish'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.amber,
                                side: BorderSide(
                                    color: Colors.amber.withValues(alpha: 0.5)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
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
      },
    );
  }

  /// Helper: Build earning stat card
  Widget _buildEarningStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Load marketplace earnings data
  Future<Map<String, dynamic>> _loadMarketplaceEarnings() async {
    try {
      final user = firebase_auth.FirebaseAuth.instance.currentUser;
      if (user == null) return {};

      final marketplaceService = MarketplaceService();
      final earnings = await marketplaceService.getCreatorEarnings(user.uid);

      // Track if earnings widget is shown
      if (earnings['publishedNotes'] != null &&
          earnings['publishedNotes'] > 0) {
        _analytics.logEvent(
          eventName: 'dashboard_marketplace_widget_shown',
          parameters: {
            'total_earnings': earnings['totalEarnings'],
            'published_notes': earnings['publishedNotes'],
          },
        );
      }

      return earnings;
    } catch (e) {
      Logger.error('Error loading marketplace earnings: $e');
      return {};
    }
  }

  /// Show publish options bottom sheet
  void _showPublishOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).primaryColor.withValues(alpha: 0.95),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.95),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What do you want to publish?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.description, color: Colors.white),
              ),
              title: const Text(
                'Study Notes',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Upload PDF notes to marketplace',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PublishNoteScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.collections, color: Colors.white),
              ),
              title: const Text(
                'Flashcard Deck',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Feature under development',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
              enabled: false,
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }

  /// 🚀 OPTIMIZATION: Skeleton loader for perceived performance
  Widget _buildSkeletonLoader(BuildContext context) {
    return Scaffold(
      body: Container(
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
        child: CustomScrollView(
          controller: _scrollController,
          // Use BouncingScrollPhysics to prevent scroll glitches
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            // App Bar
            SliverAppBar(
              expandedHeight: 120,
              floating: false,
              pinned: true,
              backgroundColor: Colors.black.withValues(alpha: 0.3),
              leading: IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: null,
              ),
              flexibleSpace: FlexibleSpaceBar(
                title: const Text(
                  'Dashboard',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.2),
                        Theme.of(context)
                            .colorScheme
                            .secondary
                            .withValues(alpha: 0.2),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                IconButton(
                    icon: const Icon(Icons.notifications_outlined,
                        color: Colors.white),
                    onPressed: null),
                IconButton(
                    icon: const Icon(Icons.settings_outlined,
                        color: Colors.white),
                    onPressed: null),
              ],
            ),

            // Skeleton Content
            SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 16),
                _buildSkeletonCard(200),
                const SizedBox(height: 16),
                _buildSkeletonCard(150),
                const SizedBox(height: 16),
                _buildSkeletonCard(180),
                const SizedBox(height: 16),
                _buildSkeletonCard(200),
                const SizedBox(height: 100),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonCard(double height) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      child: Center(
        child: CircularProgressIndicator(
          color: Colors.white.withValues(alpha: 0.5),
          strokeWidth: 2,
        ),
      ),
    );
  }

  // ============================================================================
  // 🚀 QUANTUM ADAPTIVE SCHEDULER UI - REVOLUTIONARY FEATURES
  // ============================================================================

  /// Contextual Message Card - Shows context-aware encouragement
  Widget _buildQuantumContextCard() {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null || _contextStateFuture == null)
      return const SizedBox.shrink();

    return FutureBuilder<ContextState>(
      future: _contextStateFuture, // ✅ Use cached future
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.purple.shade400.withValues(alpha: 0.3),
                  Colors.blue.shade400.withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2),
            ),
          );
        }

        if (!snapshot.hasData) return const SizedBox.shrink();

        final contextState = snapshot.data!;
        final readiness = contextState.calculateStudyReadiness();
        final message = contextState.getContextualMessage();

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.purple.shade400.withValues(alpha: 0.3),
                Colors.blue.shade400.withValues(alpha: 0.2),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Message
              Row(
                children: [
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Study Readiness
              Row(
                children: [
                  const Text(
                    '📊 Your study readiness:',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(readiness * 100).toInt()}%',
                    style: TextStyle(
                      color: readiness > 0.7
                          ? Colors.greenAccent
                          : readiness > 0.4
                              ? Colors.orangeAccent
                              : Colors.redAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Key Factors
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildContextFactor(
                    '⚡ Energy',
                    contextState.estimatedEnergyLevel > 0.7
                        ? 'High'
                        : contextState.estimatedEnergyLevel > 0.4
                            ? 'Medium'
                            : 'Low',
                    contextState.estimatedEnergyLevel > 0.6,
                  ),
                  _buildContextFactor(
                    '😌 Stress',
                    contextState.currentStressLevel < 0.4
                        ? 'Low'
                        : contextState.currentStressLevel < 0.7
                            ? 'Medium'
                            : 'High',
                    contextState.currentStressLevel < 0.5,
                  ),
                  _buildContextFactor(
                    '📱 Focus',
                    !contextState.highSocialMediaUse ? 'Good' : 'Distracted',
                    !contextState.highSocialMediaUse,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContextFactor(String label, String value, bool isGood) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isGood
            ? Colors.green.withValues(alpha: 0.2)
            : Colors.orange.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isGood
              ? Colors.greenAccent.withValues(alpha: 0.3)
              : Colors.orangeAccent.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  /// Micro-Session Quick Actions - One-tap short study sessions
  Widget _buildMicroSessionActions() {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null || _microSessionsFuture == null)
      return const SizedBox.shrink();

    return FutureBuilder<List<MicroSession>>(
      future: _microSessionsFuture, // ✅ Use cached future
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.cyan.shade400.withValues(alpha: 0.3),
                  Colors.teal.shade400.withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final sessions = snapshot.data!.take(3).toList();

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.cyan.shade400.withValues(alpha: 0.3),
                Colors.teal.shade400.withValues(alpha: 0.2),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Row(
                children: [
                  Icon(Icons.flash_on, color: Colors.yellowAccent, size: 24),
                  SizedBox(width: 8),
                  Text(
                    'Quick Study Bursts',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Session Buttons
              Row(
                children: sessions.map((session) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _buildMicroSessionButton(session),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMicroSessionButton(MicroSession session) {
    final emoji = session.durationMinutes == 5
        ? '⚡'
        : session.durationMinutes == 10
            ? '🎯'
            : '💪';
    final successPercent = (session.successProbability * 100).toInt();

    return InkWell(
      onTap: () {
        // Navigate to flashcard session with preset timer
        Navigator.pushNamed(
          context,
          AppRouter.flashcardSessionRoute,
          arguments: {
            'courseId': session.courseId,
            'duration': session.durationMinutes,
            'microSession': true,
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(height: 4),
            Text(
              '${session.durationMinutes}min',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              session.type
                  .toString()
                  .split('.')
                  .last
                  .replaceAllMapped(
                    RegExp(r'([A-Z])'),
                    (match) => ' ${match.group(0)}',
                  )
                  .trim(),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$successPercent%',
                  style: TextStyle(
                    color: successPercent > 80
                        ? Colors.greenAccent
                        : Colors.orangeAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.check_circle,
                  color: successPercent > 80
                      ? Colors.greenAccent
                      : Colors.orangeAccent,
                  size: 12,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Study Habit Tracker - Shows habit formation progress
  Widget _buildHabitTrackerCard() {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null || _habitTrackerFuture == null)
      return const SizedBox.shrink();

    return FutureBuilder<List<StudyHabit>>(
      future: _habitTrackerFuture, // ✅ Use cached future
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.orange.shade400.withValues(alpha: 0.3),
                  Colors.red.shade400.withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          // No habits yet - show encouragement
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.orange.shade400.withValues(alpha: 0.3),
                  Colors.red.shade400.withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.local_fire_department,
                        color: Colors.orangeAccent, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'Build Your Study Habit',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  '🌱 Start studying at the same time each day to build a powerful habit!',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          );
        }

        // Show top habit
        final topHabit = snapshot.data!.first;
        final consistencyPercent = (topHabit.consistency * 100).toInt();

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.orange.shade400.withValues(alpha: 0.3),
                Colors.red.shade400.withValues(alpha: 0.2),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Row(
                children: [
                  Icon(Icons.local_fire_department,
                      color: Colors.orangeAccent, size: 24),
                  SizedBox(width: 8),
                  Text(
                    'Study Habit Building',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Habit details
              Text(
                '${topHabit.anchorEvent} → Study',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 12),

              // Consistency bar
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Consistency',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '$consistencyPercent%',
                        style: TextStyle(
                          color: consistencyPercent > 80
                              ? Colors.greenAccent
                              : consistencyPercent > 60
                                  ? Colors.orangeAccent
                                  : Colors.redAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: topHabit.consistency,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        consistencyPercent > 80
                            ? Colors.greenAccent
                            : consistencyPercent > 60
                                ? Colors.orangeAccent
                                : Colors.redAccent,
                      ),
                      minHeight: 8,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Streak and encouragement
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '🔥 ${topHabit.streakDays}-day streak!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                topHabit.getEncouragementMessage(),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
